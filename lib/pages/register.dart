import 'package:flutter/material.dart';

import '../components/auth_footer.dart';
import '../components/brand_mark.dart';
import '../components/google_button.dart';
import '../components/lrb_button.dart';
import '../components/lrb_nav_bar.dart';
import '../components/lrb_text_field.dart';
import '../components/page_title.dart';
import '../utils/auth_service.dart';
import '../utils/feedback.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _auth = AuthService();
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _googleBusy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_busy || _googleBusy) return;
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await _auth.register(_name.text, _email.text, _password.text);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/tournaments', (_) => false);
    } catch (error) {
      if (!mounted) return;
      showMessage(context, authErrorMessage(error));
      setState(() => _busy = false);
    }
  }

  Future<void> _registerWithGoogle() async {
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
    } catch (_) {
      if (!mounted) return;
      showMessage(context, 'Não foi possível entrar com o Google.');
      setState(() => _googleBusy = false);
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
                padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Transform.translate(
                            offset: const Offset(-10, 0),
                            child: const BackChevron(),
                          ),
                          const BrandMark.badge(size: 44),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const PageTitle(
                        call: 'CRIAR CONTA',
                        title: 'novo blader',
                        titleSize: 50,
                      ),
                      const SizedBox(height: 18),
                      LrbTextField(
                        label: 'Nome',
                        controller: _name,
                        hint: 'Como você é chamado na liga',
                        maxLength: 100,
                        textInputAction: TextInputAction.next,
                        validator:
                            (value) =>
                                (value ?? '').trim().isEmpty
                                    ? 'Informe seu nome.'
                                    : null,
                      ),
                      const SizedBox(height: 14),
                      LrbTextField(
                        label: 'E-mail',
                        controller: _email,
                        hint: 'voce@email.com',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          final text = (value ?? '').trim();
                          return text.contains('@') && text.contains('.')
                              ? null
                              : 'Informe um e-mail válido.';
                        },
                      ),
                      const SizedBox(height: 14),
                      LrbTextField(
                        label: 'Senha',
                        controller: _password,
                        hint: 'Mínimo de 6 caracteres',
                        password: true,
                        textInputAction: TextInputAction.next,
                        validator:
                            (value) =>
                                (value ?? '').length < 6
                                    ? 'A senha precisa ter pelo menos 6 caracteres.'
                                    : null,
                      ),
                      const SizedBox(height: 14),
                      LrbTextField(
                        label: 'Confirmar senha',
                        controller: _confirm,
                        hint: 'Repita a senha',
                        password: true,
                        textInputAction: TextInputAction.done,
                        validator:
                            (value) =>
                                value != _password.text
                                    ? 'As senhas não coincidem.'
                                    : null,
                      ),
                      const SizedBox(height: 18),
                      PrimaryButton(
                        label: 'Criar conta',
                        onPressed: _register,
                        loading: _busy,
                      ),
                      const SizedBox(height: 14),
                      GoogleButton(
                        label: 'Cadastrar com Google',
                        onPressed: _registerWithGoogle,
                        loading: _googleBusy,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AuthFooter(
            prompt: 'Já tem conta?',
            actionLabel: 'Entrar',
            onAction: () => Navigator.maybePop(context),
          ),
        ],
      ),
    );
  }
}
