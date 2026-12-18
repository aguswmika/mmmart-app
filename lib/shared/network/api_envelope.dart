/// The envelope around every API answer:
/// `{data, is_error, http_status, message}`.
class ApiEnvelope {
  const ApiEnvelope({
    required this.data,
    required this.isError,
    required this.httpStatus,
    this.message,
    this.requestId,
  });

  /// Parses a decoded JSON body. Throws [FormatException] if it is not an
  /// envelope.
  factory ApiEnvelope.fromJson(Object? json) {
    if (json is! Map || json['is_error'] is! bool) {
      throw const FormatException('Bukan amplop API.');
    }
    final status = json['http_status'];
    final raw = json['message'];
    final (:message, :requestId) = splitMessage(raw is String ? raw : null);
    return ApiEnvelope(
      data: json['data'],
      isError: json['is_error'] as bool,
      httpStatus: status is int ? status : 0,
      message: message,
      requestId: requestId,
    );
  }

  /// The payload; null on every error and on logout.
  final Object? data;
  final bool isError;
  final int httpStatus;

  /// Server text without the ` [Request-ID: ...]` suffix; safe for the UI.
  final String? message;

  /// The id from the suffix, to quote when reporting a problem.
  final String? requestId;

  static final _suffix = RegExp(r'\s*\[Request-ID:\s*([^\]]*)\]\s*$');

  /// Splits `text [Request-ID: id]` into the text and the id.
  static ({String? message, String? requestId}) splitMessage(String? raw) {
    if (raw == null) return (message: null, requestId: null);
    final match = _suffix.firstMatch(raw);
    if (match == null) return (message: raw.trim(), requestId: null);
    return (
      message: raw.substring(0, match.start).trim(),
      requestId: match.group(1)?.trim(),
    );
  }
}
