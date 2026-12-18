import 'dart:io';

import 'package:dio/dio.dart';

import '../failure.dart';
import 'api_envelope.dart';

/// Maps a transport or HTTP error to a [Failure]. Repositories reuse this in
/// their single `catch`.
Failure mapDioException(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
      return const NetworkFailure();
    case DioExceptionType.transformTimeout:
    case DioExceptionType.cancel:
      return const UnknownFailure();
    case DioExceptionType.unknown:
      if (e.response == null) {
        return e.error is SocketException
            ? const NetworkFailure()
            : const UnknownFailure();
      }
    case DioExceptionType.badResponse:
    case DioExceptionType.badCertificate:
      break;
  }

  final response = e.response;
  if (response == null) return const UnknownFailure();
  final status = response.statusCode;
  final message = _serverMessage(response.data);
  return switch (status) {
    401 => _unauthorized(message),
    404 => message == null ? const NotFoundFailure() : NotFoundFailure(message),
    _ =>
      message == null
          ? ServerFailure('Server bermasalah. Coba lagi.', statusCode: status)
          : ServerFailure(message, statusCode: status),
  };
}

/// Maps an error envelope (`is_error: true`) to a [Failure].
Failure mapEnvelopeError(ApiEnvelope envelope) {
  final message = envelope.message;
  return switch (envelope.httpStatus) {
    401 => _unauthorized(message),
    404 => message == null ? const NotFoundFailure() : NotFoundFailure(message),
    final status => ServerFailure(
      message ?? 'Server bermasalah. Coba lagi.',
      statusCode: status,
    ),
  };
}

/// Maps anything a repository's `catch` may see.
Failure mapError(Object error) => switch (error) {
  DioException() => mapDioException(error),
  FormatException() || TypeError() => const UnknownFailure(),
  _ => const UnknownFailure(),
};

String? _serverMessage(Object? body) {
  try {
    final message = ApiEnvelope.fromJson(body).message;
    return (message == null || message.isEmpty) ? null : message;
  } on FormatException {
    return null;
  }
}

/// Sign-in refusals carry a useful Indonesian text; the framework's English
/// `Unauthorized` (bad or expired token) must not be shown.
Failure _unauthorized(String? message) =>
    (message == null || message == 'Unauthorized')
    ? const UnauthorizedFailure()
    : UnauthorizedFailure(message);
