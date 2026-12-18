/// Turns a server photo path (`/api/v1/photos/...`) into a full URL.
///
/// Photo requests need the bearer token: load them with the app's `Dio`
/// (`ApiClient.dio`), not a client of their own.
class PhotoUrlResolver {
  const PhotoUrlResolver(this.baseUrl);

  /// Base URL without a trailing slash.
  final String baseUrl;

  /// Null when [path] is null or empty.
  String? resolve(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return path.startsWith('/') ? '$base$path' : '$base/$path';
  }
}
