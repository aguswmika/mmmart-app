import 'failure.dart';

/// State of a screen's data: not asked yet, loading, loaded or failed.
sealed class UiState<T> {
  const UiState();
}

final class UiInitial<T> extends UiState<T> {
  const UiInitial();
}

final class UiLoading<T> extends UiState<T> {
  const UiLoading();
}

final class UiSuccess<T> extends UiState<T> {
  const UiSuccess(this.data);

  final T data;
}

final class UiFailure<T> extends UiState<T> {
  const UiFailure(this.failure);

  final Failure failure;
}
