import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../l10n/strings.dart';
import '../services/auth_repository.dart';
import '../services/monitoring.dart';
import 'package:provider/provider.dart';

import '../state/auth_model.dart';
import '../state/profile_model.dart';
import '../state/settings_model.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'change_password_screen.dart';
import 'phone_number_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final s = S.of(context);
    final ok = await showConfirmDialog(context, question: s.logOutQuestion, actionLabel: s.logOutShort);
    if (!ok || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await context.read<AuthModel>().logout();
    messenger.hideCurrentSnackBar();
  }

  /// Галерея, камера або (якщо фото вже є) видалення. Фото вантажиться у Firebase Storage.
  Future<void> _changePhoto(BuildContext context) async {
    final s = S.of(context);
    final profile = context.read<ProfileModel>();
    if (profile.photoUploading) return;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(s.chooseFromGallery),
              onTap: () => Navigator.pop(sheet, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(s.takePhoto),
              onTap: () => Navigator.pop(sheet, 'camera'),
            ),
            if (profile.user?.photoUrl != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppPalette.dangerSoft),
                title: Text(s.removePhoto, style: const TextStyle(color: AppPalette.dangerSoft)),
                onTap: () => Navigator.pop(sheet, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    try {
      if (chosen == 'remove') {
        await profile.removePhoto();
        if (context.mounted) showToast(context, s.photoRemoved, kind: ToastKind.success);
      } else if (await profile.changePhoto(camera: chosen == 'camera')) {
        if (context.mounted) showToast(context, s.photoUpdated, kind: ToastKind.success);
      }
    } catch (_) {
      if (context.mounted) showToast(context, s.saveFailed, kind: ToastKind.error);
    }
  }

  /// Редагування імені — зберігається у профілі користувача у Firestore.
  Future<void> _editName(BuildContext context, String current) async {
    final s = S.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: current),
    );
    if (name == null || name.trim().isEmpty || name.trim() == current || !context.mounted) return;
    try {
      await context.read<ProfileModel>().updateName(name);
      if (context.mounted) showToast(context, s.nameUpdated, kind: ToastKind.success);
    } catch (_) {
      if (context.mounted) showToast(context, s.saveFailed, kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    // Consumer-стиль: екран перебудовується, коли змінюється профіль або налаштування.
    final profile = context.watch<ProfileModel>();
    final state = context.watch<SettingsModel>();
    final config = context.read<AppConfig>();
    final user = profile.user;
    if (user == null) return const SizedBox.shrink();
    final photo = user.photoUrl;

    return Stack(
      children: [
        const DecorBox(right: -100, bottom: -141),
        const DecorBox(left: -188, top: -181, angle: 92.54),
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Text(
                    s.profile,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.textStrong),
                  ),
                ),
                const SizedBox(height: 22),
                Center(
                  child: GestureDetector(
                    onTap: () => _changePhoto(context),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          alignment: Alignment.center,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: p.avatarBackground,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppPalette.chipBorder),
                          ),
                          child: profile.photoUploading
                              ? const CircularProgressIndicator(color: AppPalette.green)
                              : photo == null
                                  ? _Initials(user.initials, dark: state.darkTheme)
                                  : photo.startsWith('http')
                                      ? Image.network(
                                          photo,
                                          width: 84,
                                          height: 84,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => _Initials(user.initials, dark: state.darkTheme),
                                        )
                                      : Image.file(
                                          File(photo),
                                          width: 84,
                                          height: 84,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => _Initials(user.initials, dark: state.darkTheme),
                                        ),
                        ),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: AppPalette.primaryGradient,
                              border: Border.all(color: p.background, width: 2),
                            ),
                            child: const Icon(Icons.edit_rounded, size: 14, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => _editName(context, user.fullName),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          user.fullName,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.edit_outlined, size: 16, color: p.muted),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(user.email, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: p.muted)),
                const SizedBox(height: 34),
                _SectionTitle(s.account),
                _SettingsTile(title: s.myPhone, onTap: () => showPhoneDialog(context)),
                const SizedBox(height: 12),
                _SettingsTile(
                  title: s.changePhoneNumber,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PhoneNumberScreen()),
                  ),
                ),
                const SizedBox(height: 12),
                _SettingsTile(
                  title: s.changePassword,
                  onTap: () => user.hasPassword
                      ? Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChangePasswordScreen()))
                      : showToast(context, s.authError(AuthError.noPasswordProvider), kind: ToastKind.info),
                ),
                const SizedBox(height: 12),
                _SectionTitle(s.settings),
                _SettingsTile(
                  title: '${s.interfaceLanguage}: ${s.languageName}',
                  onTap: () => showLanguageDialog(context),
                ),
                const SizedBox(height: 12),
                _SettingsTile(
                  title: s.statusNotifications,
                  trailing: AppToggle(value: state.statusNotifications, onChanged: state.setStatusNotifications),
                  onTap: () => state.setStatusNotifications(!state.statusNotifications),
                ),
                const SizedBox(height: 12),
                _SettingsTile(
                  title: s.darkTheme,
                  trailing: AppToggle(value: state.darkTheme, onChanged: state.setDarkTheme),
                  onTap: () => state.setDarkTheme(!state.darkTheme),
                ),
                const SizedBox(height: 12),
                _SectionTitle(s.aboutApp),
                _InfoRow(label: s.environment, value: config.label),
                _InfoRow(label: s.analytics, value: config.enableAnalytics ? s.on : s.off),
                _InfoRow(label: s.logging, value: config.enableLogging ? s.on : s.off),
                if (kDebugMode) ...[
                  const SizedBox(height: 12),
                  _SectionTitle(s.diagnostics),
                  _SettingsTile(
                    title: s.sendTestError,
                    onTap: () async {
                      await CrashReporter.recordTestError();
                      if (context.mounted) showToast(context, s.testErrorSent, kind: ToastKind.success);
                    },
                  ),
                  const SizedBox(height: 12),
                  _SettingsTile(title: s.testCrash, onTap: CrashReporter.testCrash),
                ],
                const SizedBox(height: 18),
                Material(
                  color: p.surface,
                  shape: RoundedRectangleBorder(
                    side: const BorderSide(color: AppPalette.dangerSoft),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: InkWell(
                    onTap: () => _logout(context),
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 54,
                      child: Center(
                        child: Text(
                          s.logOut,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.dangerSoft,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Рядок «назва — значення» (інформація про збірку).
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: p.muted))),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text)),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: context.palette.hint,
          ),
        ),
      );
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.title, required this.onTap, this.trailing});

  final String title;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: p.borderLight),
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: trailing == null ? 55 : 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: p.text),
                  ),
                ),
                trailing ?? Icon(Icons.chevron_right_rounded, size: 22, color: p.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppToggle extends StatelessWidget {
  const AppToggle({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 40,
        height: 24,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? AppPalette.green : context.palette.disabled,
          borderRadius: BorderRadius.circular(12),
          border: value ? null : Border.all(color: context.palette.border.withValues(alpha: 0.6)),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 18,
            height: 18,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials(this.text, {required this.dark});
  final String text;
  final bool dark;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: dark ? AppPalette.chipBorder : AppPalette.greenDark,
        ),
      );
}

/// Діалог зміни імені. Контролер живе разом із діалогом і звільняється,
/// лише коли діалог повністю зник (після анімації закриття).
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AlertDialog(
      title: Text(s.editName),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: s.fullName),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        TextButton(onPressed: () => Navigator.pop(context, _controller.text), child: Text(s.save)),
      ],
    );
  }
}
