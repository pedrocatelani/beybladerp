import 'package:flutter/material.dart';

import '../components/auth_footer.dart';
import '../components/brand_mark.dart';
import '../components/google_button.dart';
import '../components/lrb_button.dart';
import '../components/lrb_text_field.dart';
import '../components/page_title.dart';
import '../theme.dart';
import '../utils/auth_service.dart';
import '../utils/feedback.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _auth = AuthService();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _googleBusy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy || _googleBusy) return;
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      showMessage(context, 'Informe e-mail e senha.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _auth.signInWithEmail(email, _password.text);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/tournaments', (_) => false);
    } catch (error) {
      if (!mounted) return;
      showMessage(context, authErrorMessage(error));
      setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_busy || _googleBusy) return;
    setState(() => _googleBusy = true);
    try {
      final result = await _auth.signInWithGoogle();
      if (!mounted) return;
      switch (result) {
        case GoogleSignInResult.cancelled:
          setState(() => _googleBusy = false);
        case GoogleSignInResult.existingUser:
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/tournaments',
            (_) => false,
          );
        case GoogleSignInResult.newUser:
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/complete-profile',
            (_) => false,
          );
      }
    } catch (error) {
      if (!mounted) return;
      showMessage(context, 'Não foi possível entrar com o Google.');
      setState(() => _googleBusy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      showMessage(context, 'Digite seu e-mail para recuperar a senha.');
      return;
    }
    try {
      await _auth.sendPasswordReset(email);
      if (!mounted) return;
      showMessage(context, 'Enviamos um link de redefinição para $email.');
    } catch (error) {
      if (!mounted) return;
      showMessage(context, authErrorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
                child: Column(
                  children: [
                    const BrandMark(height: 110),
                    const SizedBox(height: 14),
                    Text(
                      'LIGA RIOPRETENSE DE BEYBLADE',
                      style: LrbText.call(
                        10,
                        color: LrbColors.petrol,
                        weight: FontWeight.w500,
                        spacing: 0.38,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    const PageTitle(
                      call: 'BEM-VINDO,',
                      title: 'blader!',
                      titleSize: 58,
                      callSize: 18,
                      centered: true,
                    ),
                    const SizedBox(height: 28),
                    LrbTextField(
                      label: 'E-mail',
                      controller: _email,
                      hint: 'voce@email.com',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                    ),
                    const SizedBox(height: 16),
                    LrbTextField(
                      label: 'Senha',
                      controller: _password,
                      hint: 'Sua senha',
                      password: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _resetPassword,
                        child: const Text('Esqueci minha senha'),
                      ),
                    ),
                    PrimaryButton(
                      label: 'Entrar',
                      onPressed: _signIn,
                      loading: _busy,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(child: Divider(color: LrbColors.border)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'OU',
                            style: LrbText.call(
                              11,
                              color: LrbColors.muted,
                              weight: FontWeight.w400,
                              spacing: 0.2,
                            ),
                          ),
                        ),
                        const Expanded(child: Divider(color: LrbColors.border)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GoogleButton(
                      label: 'Entrar com Google',
                      onPressed: _signInWithGoogle,
                      loading: _googleBusy,
                    ),
                  ],
                ),
              ),
            ),
          ),
          AuthFooter(
            prompt: 'Ainda não tem conta?',
            actionLabel: 'Cadastre-se',
            onAction: () => Navigator.pushNamed(context, '/register'),
          ),
        ],
      ),
    );
  }
}
