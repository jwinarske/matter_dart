// hooks/build.dart
//
// Dart build hook (package:hooks) that builds the Matter SDK + C++ bridge.
// This is a stub — full implementation in PR 3.

import 'dart:io';
import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    stdout.writeln('[matter_dart hook] SDK build NYI — stub hook.');
    stdout.writeln('  Full build hook coming in a future PR.');
  });
}
