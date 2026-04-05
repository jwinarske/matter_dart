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

// exceptions.dart — Exception types for the Matter bridge.

/// Payload decoded from a 0x30 MatterError wire message.
class MatterErrorPayload {
  final int code;
  final String message;

  const MatterErrorPayload({required this.code, required this.message});

  @override
  String toString() =>
      'MatterErrorPayload(code: 0x${code.toRadixString(16)}, '
      'message: $message)';
}

/// Thrown when the Matter controller fails to initialise.
class MatterInitException implements Exception {
  final String message;
  const MatterInitException(this.message);

  @override
  String toString() => 'MatterInitException: $message';
}

/// Thrown when commissioning fails.
class MatterCommissionException implements Exception {
  final String message;
  const MatterCommissionException(this.message);

  @override
  String toString() => 'MatterCommissionException: $message';
}

/// Thrown when an operation (read, write, invoke) fails.
class MatterOperationException implements Exception {
  final String message;
  const MatterOperationException(this.message);

  @override
  String toString() => 'MatterOperationException: $message';
}

/// Thrown when a node is not found in the fabric.
class MatterNodeNotFoundException implements Exception {
  final int nodeId;
  const MatterNodeNotFoundException(this.nodeId);

  @override
  String toString() =>
      'MatterNodeNotFoundException: node 0x${nodeId.toRadixString(16)} '
      'not found in fabric';
}

/// Thrown when a group multicast command fails.
class MatterGroupCommandException implements Exception {
  final String message;
  const MatterGroupCommandException(this.message);

  @override
  String toString() => 'MatterGroupCommandException: $message';
}
