/// Reason an operation failed. Every failure carries a message for the user.
sealed class Failure {
  const Failure(this.message);

  final String message;
}

/// No connection, timeout or other transport error.
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Tidak ada koneksi internet.']);
}

/// The server answered with an error; [message] is the server's own text.
final class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.statusCode});

  final int? statusCode;
}

/// The session is no longer valid (401 after a failed refresh).
final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'Sesi berakhir. Silakan masuk lagi.',
  ]);
}

/// The requested record does not exist (404).
final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Data tidak ditemukan.']);
}

/// Anything else, including unexpected response shapes.
final class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Terjadi kesalahan. Coba lagi.']);
}
