import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/mmmart_logo.dart';

/// Shown while the stored session is being checked.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MmmartLogo(width: 220),
            SizedBox(height: 32),
            CircularProgressIndicator(semanticsLabel: 'Memeriksa sesi'),
          ],
        ),
      ),
    );
  }
}
