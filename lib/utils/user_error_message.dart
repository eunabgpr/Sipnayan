import 'dart:io';

String userFriendlyError(Object error,
    {String fallback = 'Please try again.'}) {
  final message = error.toString().toLowerCase();
  final isConnectionFailure = error is SocketException ||
      message.contains('clientexception') ||
      message.contains('socket') ||
      message.contains('connection') ||
      message.contains('timed out') ||
      message.contains('failed host lookup') ||
      message.contains('no address associated with hostname') ||
      message.contains('software caused connection abort');

  if (isConnectionFailure) {
    return 'Please connect online and try again.';
  }

  return error.toString().replaceFirst('Exception: ', '').trim().isEmpty
      ? fallback
      : error.toString().replaceFirst('Exception: ', '').trim();
}
