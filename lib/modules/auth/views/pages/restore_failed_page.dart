import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/mmmart_logo.dart';
import '../../controllers/session_controller.dart';

/// Tokens exist but the account could not be checked; offers a retry.
class RestoreFailedPage extends StatelessWidget {
  const RestoreFailedPage({super.key, required this.session});

  final SessionController session;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: MmmartLogo(width: 220)),
                const SizedBox(height: 32),
                SignalBuilder(
                  builder: (context) {
                    final state = session.state.value;
                    final message = state is SessionRestoreFailed
                        ? state.failure.message
                        : 'Terjadi kesalahan. Coba lagi.';
                    return Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 16,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: session.restore,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
