//
//    Copyright (c) 2026 Joel Winarske
//
//    Licensed under the Apache License, Version 2.0 (the "License");
//    you may not use this file except in compliance with the License.
//    You may obtain a copy of the License at
//
//        http://www.apache.org/licenses/LICENSE-2.0
//
//    Unless required by applicable law or agreed to in writing, software
//    distributed under the License is distributed on an "AS IS" BASIS,
//    WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//    See the License for the specific language governing permissions and
//    limitations under the License.
//

// hooks/build.dart
//
// Dart build hook (package:hooks) that:
//   1. Checks whether the Matter SDK is already built (cached in .dart_tool/)
//   2. If not, runs scripts/activate.sh + gn gen + ninja
//   3. Compiles the thin C++ bridge (src/matter_bridge.cpp) against the
//      SDK's static libraries + headers
//   4. Outputs a CodeAsset pointing at libmatter_bridge.so
//
// The hook is run automatically by `dart run`, `flutter build`, and `dart test`
// via the hooks runner in the Dart/Flutter SDK toolchain.
//
// Environment variables that control the hook:
//   MATTER_SDK_PATH   — path to a pre-cloned connectedhomeip repo (optional)
//   MATTER_BUILD_DIR  — path to a pre-built SDK output directory (optional)
//   MATTER_SKIP_BUILD — set to "1" to skip SDK build (assumes already built)

import 'dart:io';
import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:path/path.dart' as path;

void main(List<String> args) async {
  await build(args, (input, output) async {
    final os = input.config.code.targetOS;
    final arch = input.config.code.targetArchitecture;
    final pkgDir = input.packageRoot.toFilePath();
    final outDir = input.outputDirectory.toFilePath();

    // ── Step 1: locate or clone the Matter SDK ──────────────────────────────
    final sdkPath = _locateSdk(pkgDir) ?? await _cloneSdk(pkgDir, output);

    // ── Step 2: build the Matter SDK if needed ──────────────────────────────
    final buildDir = await _buildSdk(sdkPath, outDir, os, arch, output);

    // ── Step 3: compile the bridge ──────────────────────────────────────────
    final bridgeLib = await _compileBridge(
      pkgDir,
      sdkPath,
      buildDir,
      outDir,
      os,
      arch,
      output,
    );

    // ── Step 4: register the CodeAsset ──────────────────────────────────────
    output.assets.code.add(
      CodeAsset(
        package: input.packageName,
        name: 'matter_bridge',
        linkMode: DynamicLoadingBundled(),
        file: Uri.file(bridgeLib),
      ),
    );

    // Mark SDK source files as dependencies so the hook re-runs on changes
    output.dependencies.add(Uri.file('$pkgDir/src/matter_bridge.cpp'));
    output.dependencies.add(Uri.file('$pkgDir/src/matter_bridge.h'));
    output.dependencies.add(Uri.file('$pkgDir/src/matter_types.h'));
    output.dependencies.add(Uri.file('$pkgDir/src/attribute_bridge.cpp'));
    output.dependencies.add(Uri.file('$pkgDir/src/attribute_bridge.h'));
    output.dependencies.add(Uri.file('$pkgDir/src/group_bridge.cpp'));
    output.dependencies.add(Uri.file('$pkgDir/src/group_bridge.h'));
    output.dependencies.add(Uri.file('$pkgDir/src/commissioning_bridge.cpp'));
    output.dependencies.add(Uri.file('$pkgDir/src/commissioning_bridge.h'));
    output.dependencies.add(Uri.file('$pkgDir/src/tlv_decoder.cpp'));
    output.dependencies.add(Uri.file('$pkgDir/src/tlv_decoder.h'));
  });
}

// ── SDK location logic ────────────────────────────────────────────────────────

String? _locateSdk(String pkgDir) {
  // 1. Explicit env var
  final env = Platform.environment['MATTER_SDK_PATH'];
  if (env != null && Directory(env).existsSync()) return env;

  // 2. Vendored under the package (not recommended — 4 GB checkout)
  final vendored = '$pkgDir/third_party/connectedhomeip';
  if (Directory(vendored).existsSync()) return vendored;

  // 3. ~/.matter/connectedhomeip (user-level cache)
  final home = Platform.environment['HOME'] ?? '';
  final cached = '$home/.matter/connectedhomeip';
  if (Directory(cached).existsSync()) return cached;

  return null;
}

Future<String> _cloneSdk(String pkgDir, BuildOutputBuilder output) async {
  final home = Platform.environment['HOME'] ?? pkgDir;
  final dest = '$home/.matter/connectedhomeip';
  stdout.writeln('[matter_dart hook] Cloning Matter SDK into $dest ...');
  stdout.writeln(
    '  This is a large repo (~1 GB). Set MATTER_SDK_PATH to skip.',
  );

  await _run('git', [
    'clone',
    '--depth=1',
    'https://github.com/project-chip/connectedhomeip',
    dest,
  ]);
  stdout.writeln(
    '[matter_dart hook] Initialising submodules (takes ~10 min)...',
  );
  await _run('git', [
    'submodule',
    'update',
    '--init',
    '--recursive',
  ], workingDirectory: dest);
  return dest;
}

// ── SDK build logic ───────────────────────────────────────────────────────────

Future<String> _buildSdk(
  String sdkPath,
  String outDir,
  OS os,
  Architecture arch,
  BuildOutputBuilder output,
) async {
  if (Platform.environment['MATTER_SKIP_BUILD'] == '1') {
    final prebuilt = Platform.environment['MATTER_BUILD_DIR'] ?? '';
    if (prebuilt.isNotEmpty && Directory(prebuilt).existsSync()) {
      return prebuilt;
    }
  }

  // Check for a build stamp file to avoid rebuilding every time
  final stamp = File('$outDir/.matter_sdk_built');
  final buildDir = '$outDir/matter_sdk_out/${_archStr(arch)}';

  if (stamp.existsSync()) {
    stdout.writeln('[matter_dart hook] Matter SDK already built (stamp found)');
    return buildDir;
  }

  stdout.writeln(
    '[matter_dart hook] Building Matter SDK — this takes 15–45 min',
  );
  stdout.writeln('  SDK: $sdkPath');
  stdout.writeln('  Out: $buildDir');

  // Bootstrap the Matter environment (installs Python deps, gn, ninja)
  await _run('bash', [
    '-c',
    'source $sdkPath/scripts/activate.sh',
  ], workingDirectory: sdkPath);

  // GN args for a minimal controller-only build
  final gnArgs = [
    'chip_build_controller=true',
    'is_debug=false',
    'chip_detail_logging=false',
    'chip_progress_logging=true',
    'enable_rtti=false',
    'chip_build_tests=false',
    'chip_build_tools=false',
    if (os == OS.linux && arch == Architecture.arm64) 'target_cpu="arm64"',
  ].join(' ');

  await _run('gn', [
    'gen',
    buildDir,
    '--args=$gnArgs',
  ], workingDirectory: sdkPath);
  await _run('ninja', [
    '-C',
    buildDir,
    'src/controller:controller',
  ], workingDirectory: sdkPath);

  stamp.writeAsStringSync(DateTime.now().toIso8601String());
  return buildDir;
}

// ── Bridge compilation ────────────────────────────────────────────────────────

Future<String> _compileBridge(
  String pkgDir,
  String sdkPath,
  String buildDir,
  String outDir,
  OS os,
  Architecture arch,
  BuildOutputBuilder output,
) async {
  final ext = os == OS.macOS ? '.dylib' : '.so';
  final libOut = '$outDir/libmatter_bridge$ext';

  // Include paths needed by the bridge
  final includes = [
    '$sdkPath/src',
    '$sdkPath/src/include',
    '$sdkPath/src/lib',
    '$sdkPath/src/app',
    '$sdkPath/src/controller',
    '$sdkPath/third_party/nlassert/repo/include',
    '$sdkPath/third_party/nlio/repo/include',
    '$sdkPath/zzz_generated/app-common',
    '$pkgDir/src', // bridge headers
  ].expand((p) => ['-I', p]).toList();

  // SDK static libs to link
  final libs = [
    '$buildDir/obj/src/controller/libController.a',
    '$buildDir/obj/src/app/libCHIPAppLayer.a',
    '$buildDir/obj/src/messaging/libMessaging.a',
    '$buildDir/obj/src/transport/libTransport.a',
    '$buildDir/obj/src/crypto/libChipCrypto.a',
    '$buildDir/obj/src/system/libSystemLayer.a',
    '$buildDir/obj/src/platform/linux/libLinux.a',
    '$buildDir/obj/src/inet/libInetLayer.a',
    '$buildDir/obj/src/lib/support/libSupportLayer.a',
  ];

  await _run('clang++', [
    '-std=c++17',
    '-fPIC', '-shared',
    '-O2',
    '-DCHIP_HAVE_CONFIG_H',
    ...includes,
    '$pkgDir/src/matter_bridge.cpp',
    '$pkgDir/src/attribute_bridge.cpp',
    '$pkgDir/src/tlv_decoder.cpp',
    '$pkgDir/src/group_bridge.cpp',
    '$pkgDir/src/commissioning_bridge.cpp',
    _findDartApiDlC(pkgDir),
    '-o', libOut,
    ...libs,
    '-lpthread', '-ldl',
    if (os == OS.linux) '-latomic',
    if (os == OS.macOS) ...['-framework', 'Foundation'],
  ]);

  return libOut;
}

// ── Helpers ───────────────────────────────────────────────────────────────────

String _archStr(Architecture arch) => switch (arch) {
  Architecture.x64 => 'linux-x64',
  Architecture.arm64 => 'linux-arm64',
  _ => 'unknown',
};

/// Locate dart_api_dl.c, which is required to initialise the Dart DL API.
///
/// Search order:
///   1. DART_API_DL_C env var (explicit override)
///   2. <dart_sdk>/include/dart_api_dl.c   (standard SDK layout)
///   3. $pkgDir/src/dart_api_dl.c          (manually copied fallback)
///
/// If none of the above exist, a descriptive error is thrown so the developer
/// knows what to do.
String _findDartApiDlC(String pkgDir) {
  // 1. Explicit override
  final envPath = Platform.environment['DART_API_DL_C'];
  if (envPath != null && File(envPath).existsSync()) return envPath;

  // 2. Derive from the running dart executable: dart → bin/dart → sdk root
  final dartExe = Platform.resolvedExecutable;
  final sdkRoot = path.dirname(path.dirname(dartExe));
  final sdkCandidate = path.join(sdkRoot, 'include', 'dart_api_dl.c');
  if (File(sdkCandidate).existsSync()) return sdkCandidate;

  // 3. Manually copied into src/
  final localCandidate = '$pkgDir/src/dart_api_dl.c';
  if (File(localCandidate).existsSync()) return localCandidate;

  throw Exception(
    '[matter_dart hook] dart_api_dl.c not found.\n'
    'Tried:\n'
    '  $sdkCandidate\n'
    '  $localCandidate\n'
    'Fix options:\n'
    '  • Copy <dart_sdk>/include/dart_api_dl.c to $pkgDir/src/\n'
    '  • Set the DART_API_DL_C environment variable to its full path.',
  );
}

Future<void> _run(
  String exe,
  List<String> args, {
  String? workingDirectory,
}) async {
  final result = await Process.run(
    exe,
    args,
    workingDirectory: workingDirectory,
    runInShell: true,
  );
  if (result.exitCode != 0) {
    throw ProcessException(
      exe,
      args,
      result.stderr.toString(),
      result.exitCode,
    );
  }
}
