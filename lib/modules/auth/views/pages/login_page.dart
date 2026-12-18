import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../../app/di.dart';
import '../../../../app/theme.dart';
import '../../../../shared/widgets/glass_surface.dart';
import '../../../../shared/widgets/mmmart_logo.dart';
import '../../controllers/login_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final LoginController _controller;
  late final TextEditingController _emailField;
  final _passwordField = TextEditingController();
  bool _hidePassword = true;

  @override
  void initState() {
    super.initState();
    _controller = getIt<LoginController>();
    _emailField = TextEditingController(text: _controller.email.value);
  }

  @override
  void dispose() {
    _emailField.dispose();
    _passwordField.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    _controller.signIn(_passwordField.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MmmartLogo(width: 220),
                const SizedBox(height: 16),
                const Text(
                  'Aplikasi supervisor tenant',
                  style: TextStyle(color: AppColors.muted, fontSize: 16),
                ),
                const SizedBox(height: 32),
                GlassSurface(
                  padding: const EdgeInsets.all(20),
                  child: AutofillGroup(child: _form()),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Lupa kata sandi? Hubungi admin MMMart.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _form() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _emailField,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username],
          autocorrect: false,
          decoration: const InputDecoration(labelText: 'Email'),
          onChanged: _controller.setEmail,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _passwordField,
          obscureText: _hidePassword,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: 'Kata sandi',
            suffixIcon: IconButton(
              tooltip: _hidePassword
                  ? 'Tampilkan kata sandi'
                  : 'Sembunyikan kata sandi',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                _hidePassword ? Icons.visibility : Icons.visibility_off,
              ),
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
            ),
          ),
        ),
        SignalBuilder(
          builder: (context) {
            final message = _controller.errorMessage.value;
            if (message == null) return const SizedBox(height: 24);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.alert),
                ),
              ),
            );
          },
        ),
        SignalBuilder(
          builder: (context) {
            final loading = _controller.isLoading.value;
            return FilledButton(
              onPressed: loading ? null : _submit,
              child: loading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColors.white,
                      ),
                    )
                  : const Text('Masuk'),
            );
          },
        ),
      ],
    );
  }
}
