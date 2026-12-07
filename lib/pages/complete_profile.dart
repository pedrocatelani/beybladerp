import 'package:flutter/material.dart';

import '../components/auth_footer.dart';
import '../components/brand_mark.dart';
import '../components/lrb_button.dart';
import '../components/lrb_text_field.dart';
import '../components/page_title.dart';
import '../components/user_avatar.dart';
import '../theme.dart';
import '../utils/auth_service.dart';
import '../utils/feedback.dart';

class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({super.key});

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  final _auth = AuthService();
  late final TextEditingController _name = TextEditingController(
    text: _auth.currentUser?.displayName ?? '',
  );
  bool _usePhoto = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_busy) return;
    if (_name.text.trim().isEmpty) {
      showMessage(context, 'Informe seu nome.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _auth.completeProfile(_name.text, useGooglePhoto: _usePhoto);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/tournaments', (_) => false);
    } catch (_) {
      if (!mounted) return;
      showMessage(
        context,
        'Não foi possível concluir o cadastro. Tente novamente.',
      );
      setState(() => _busy = false);
    }
  }

  Future<void> _switchAccount() async {
    if (_busy) return;
    setState(() => _busy = true);
    await _auth.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
                child: Column(
                  children: [
                    const BrandMark(height: 80),
                    const SizedBox(height: 12),
                    const PageTitle(
                      call: 'QUASE LÁ,',
                      title: 'complete seu perfil',
                      titleSize: 44,
                      divider: false,
                      centered: true,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'É o seu primeiro acesso com o Google. Confirme como você quer aparecer para a equipe.',
                      textAlign: TextAlign.center,
                      style: LrbText.body(
                        14,
                        color: LrbColors.softText,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: LrbColors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: LrbColors.border, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          UserAvatar(
                            name: user?.displayName ?? user?.email ?? '',
                            size: 44,
                            background: LrbColors.petrol,
                            foreground: LrbColors.white,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.displayName ?? 'Conta Google',
                                  overflow: TextOverflow.ellipsis,
                                  style: LrbText.body(
                                    15,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  user?.email ?? '',
                                  overflow: TextOverflow.ellipsis,
                                  style: LrbText.body(
                                    13,
                                    color: LrbColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    LrbTextField(
                      label: 'Nome',
                      controller: _name,
                      maxLength: 100,
                      helper: 'Veio da sua conta Google. Pode editar.',
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => setState(() => _usePhoto = !_usePhoto),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Row(
                          children: [
                            Checkbox(
                              value: _usePhoto,
                              onChanged:
                                  (value) => setState(
                                    () => _usePhoto = value ?? false,
                                  ),
                            ),
                            Expanded(
                              child: Text(
                                'Usar a foto da conta Google no perfil',
                                style: LrbText.body(14),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    PrimaryButton(
                      label: 'Concluir',
                      onPressed: _finish,
                      loading: _busy,
                    ),
                    TextButton(
                      onPressed: _switchAccount,
                      child: const Text('Sair e usar outra conta'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const AuthFooter(),
        ],
      ),
    );
  }
}
