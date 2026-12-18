import 'package:material_ui/material_ui.dart';

import 'app/di.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'modules/auth/controllers/session_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setupDi();
  final session = getIt<SessionController>();
  session.restore();
  runApp(MMMartApp(session: session));
}

class MMMartApp extends StatefulWidget {
  const MMMartApp({super.key, required this.session});

  final SessionController session;

  @override
  State<MMMartApp> createState() => _MMMartAppState();
}

class _MMMartAppState extends State<MMMartApp> {
  late final AppRouter _router = buildRouter(widget.session);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'MMMart',
      theme: appTheme,
      routerConfig: _router.router,
    );
  }
}
