import 'package:material_ui/material_ui.dart';

import '../../app/di.dart';
import '../../modules/stock/repositories/photo_url_resolver.dart';
import '../storage/token_storage.dart';
import 'product_photo.dart';

/// A [ProductPhoto] for a server photo [path]: the full URL comes from
/// [PhotoUrlResolver] and the request carries the bearer token.
///
/// The token is read once when the widget is created. If it has expired the
/// photo fails to load and the placeholder shows; the next API call refreshes
/// the token and a later screen reads the new one.
class AuthorizedPhoto extends StatefulWidget {
  const AuthorizedPhoto({super.key, required this.path, this.size = 72});

  final String? path;
  final double size;

  @override
  State<AuthorizedPhoto> createState() => _AuthorizedPhotoState();
}

class _AuthorizedPhotoState extends State<AuthorizedPhoto> {
  late final Future<Map<String, String>?> _headers = _readHeaders();

  Future<Map<String, String>?> _readHeaders() async {
    final token = await getIt<TokenStorage>().readAccessToken();
    return token == null ? null : {'Authorization': 'Bearer $token'};
  }

  @override
  Widget build(BuildContext context) {
    final url = getIt<PhotoUrlResolver>().resolve(widget.path);
    if (url == null) return ProductPhoto(url: null, size: widget.size);
    return FutureBuilder<Map<String, String>?>(
      future: _headers,
      builder: (context, snapshot) => ProductPhoto(
        url: snapshot.connectionState == ConnectionState.done ? url : null,
        headers: snapshot.data,
        size: widget.size,
      ),
    );
  }
}
