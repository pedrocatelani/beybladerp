import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../components/brand_mark.dart';
import '../components/lrb_button.dart';
import '../components/lrb_nav_bar.dart';
import '../components/status_pill.dart';
import '../components/user_avatar.dart';
import '../components/player_avatar.dart';
import '../models/app_user.dart';
import '../theme.dart';
import '../utils/auth_service.dart';
import '../utils/feedback.dart';
import '../utils/formatters.dart';
import '../utils/photo_service.dart';
import '../utils/user_repository.dart';

enum _PhotoAction { gallery, camera, remove }

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _auth = AuthService();
  final _users = UserRepository();
  late final Stream<AppUser?> _stream = _users.watch(_auth.currentEmail);
  bool _busy = false;

  Future<void> _changePhoto() async {
    if (_busy) return;
    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      backgroundColor: LrbColors.paper,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => const _PhotoSheet(),
    );
    if (action == null || !mounted) return;

    setState(() => _busy = true);
    try {
      if (action == _PhotoAction.remove) {
        await _users.updatePhoto(_auth.currentEmail, '');
        PlayerAvatar.evict(_auth.currentEmail);
        if (mounted) showMessage(context, 'Foto removida.');
      } else {
        final source =
            action == _PhotoAction.camera
                ? ImageSource.camera
                : ImageSource.gallery;
        final photo = await pickPhotoBase64(source);
        if (photo != null) {
          await _users.updatePhoto(_auth.currentEmail, photo);
          PlayerAvatar.evict(_auth.currentEmail);
          if (mounted) showMessage(context, 'Foto atualizada.');
        }
      }
    } on PhotoTooLargeException {
      if (mounted) {
        showMessage(context, 'A imagem passa de 1 MB. Escolha uma menor.');
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Não foi possível atualizar a foto.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editName(AppUser user) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: user.name),
    );
    if (name == null || name.isEmpty || name == user.name || !mounted) return;
    try {
      await _auth.updateDisplayName(name);
      if (mounted) showMessage(context, 'Nome atualizado.');
    } catch (_) {
      if (mounted) showMessage(context, 'Não foi possível atualizar o nome.');
    }
  }

  Future<void> _signOut() async {
    if (_busy) return;
    setState(() => _busy = true);
    await _auth.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return LrbNavScaffold(
      current: 1,
      body: StreamBuilder<AppUser?>(
        stream: _stream,
        builder: (context, snapshot) {
          final user = snapshot.data;
          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: LrbNavBar.clearance),
            child: Column(
              children: [
                BrandHeader(
                  bottomPadding: 70,
                  child: Text(
                    'perfil',
                    style: LrbText.title(
                      46,
                      color: LrbColors.white,
                      height: 0.9,
                    ),
                  ),
                ),
                if (user == null)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  )
                else
                  _Content(
                    user: user,
                    provider: _auth.providerLabel,
                    busy: _busy,
                    onPhoto: _changePhoto,
                    onEditName: () => _editName(user),
                    onSignOut: _signOut,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.user,
    required this.provider,
    required this.busy,
    required this.onPhoto,
    required this.onEditName,
    required this.onSignOut,
  });

  final AppUser user;
  final String provider;
  final bool busy;
  final VoidCallback onPhoto;
  final VoidCallback onEditName;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -58),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            SizedBox(
              width: 128,
              height: 128,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  UserAvatar(
                    name: user.name,
                    photo: user.photo,
                    size: 128,
                    ring: true,
                  ),
                  Positioned(
                    right: -2,
                    bottom: 2,
                    child: Material(
                      color: LrbColors.petrol,
                      shape: const CircleBorder(
                        side: BorderSide(color: LrbColors.paper, width: 3),
                      ),
                      child: IconButton(
                        tooltip: 'Trocar foto de perfil',
                        constraints: const BoxConstraints.tightFor(
                          width: 44,
                          height: 44,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: busy ? null : onPhoto,
                        icon:
                            busy
                                ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: LrbColors.white,
                                  ),
                                )
                                : const Icon(
                                  Icons.photo_camera_outlined,
                                  color: LrbColors.white,
                                  size: 20,
                                ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    user.name,
                    overflow: TextOverflow.ellipsis,
                    style: LrbText.title(
                      32,
                      weight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                ),
                if (user.isAdmin) ...[
                  const SizedBox(width: 10),
                  const StatusPill.admin(),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(user.email, style: LrbText.body(14, color: LrbColors.muted)),
            const SizedBox(height: 22),
            Container(
              decoration: BoxDecoration(
                color: LrbColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: LrbColors.cardBorder, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
                    child: Text(
                      'CONTA',
                      style: LrbText.label().copyWith(letterSpacing: 1.8),
                    ),
                  ),
                  _InfoRow(
                    label: 'Nome',
                    value: user.name,
                    trailing: Icons.edit_outlined,
                    onTap: onEditName,
                  ),
                  _InfoRow(label: 'Acesso', value: provider),
                  _InfoRow(
                    label: 'Membro desde',
                    value:
                        user.createdAt == null
                            ? '-'
                            : formatFullDate(user.createdAt!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            OutlineActionButton(
              label: 'Trocar foto de perfil',
              onPressed: busy ? null : onPhoto,
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: busy ? null : onSignOut,
              icon: const Icon(Icons.logout, size: 20),
              label: const Text('Sair da conta'),
              style: TextButton.styleFrom(
                foregroundColor: LrbColors.error,
                minimumSize: const Size(double.infinity, 48),
                textStyle: LrbText.body(15, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.trailing,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: LrbColors.divider)),
        ),
        child: Row(
          children: [
            Text(label, style: LrbText.body(14, color: LrbColors.muted)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: LrbText.body(14, weight: FontWeight.w600),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 6),
              Icon(trailing, size: 16, color: LrbColors.muted),
            ],
          ],
        ),
      ),
    );
  }
}

class _PhotoSheet extends StatelessWidget {
  const _PhotoSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFB9C0BE),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('foto de perfil', style: LrbText.title(30)),
            const SizedBox(height: 6),
            Text(
              'Imagem de até 1 MB. Ela fica salva no seu perfil.',
              style: LrbText.body(13, color: LrbColors.muted),
            ),
            const SizedBox(height: 12),
            _SheetOption(
              icon: Icons.photo_library_outlined,
              label: 'Escolher da galeria',
              onTap: () => Navigator.pop(context, _PhotoAction.gallery),
            ),
            _SheetOption(
              icon: Icons.photo_camera_outlined,
              label: 'Tirar foto',
              onTap: () => Navigator.pop(context, _PhotoAction.camera),
            ),
            _SheetOption(
              icon: Icons.delete_outline,
              label: 'Remover foto',
              color: LrbColors.error,
              onTap: () => Navigator.pop(context, _PhotoAction.remove),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetOption extends StatelessWidget {
  const _SheetOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = LrbColors.text,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: LrbColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Icon(icon, size: 22, color: color),
              const SizedBox(width: 14),
              Text(
                label,
                style: LrbText.body(15, color: color, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Seu nome'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 100,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'Como você é chamado'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
