// exceptions.dart — Exception types for the Matter bridge.

/// Payload decoded from a 0x30 MatterError wire message.
class MatterErrorPayload {
  final int code;
  final String message;

  const MatterErrorPayload({required this.code, required this.message});

  @override
  String toString() => 'MatterErrorPayload(code: 0x${code.toRadixString(16)}, '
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
