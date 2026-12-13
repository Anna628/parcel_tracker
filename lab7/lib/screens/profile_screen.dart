import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/settings_cubit.dart';
import '../config/app_config.dart';

import '../l10n/strings.dart';
import '../services/auth_repository.dart';
import '../services/monitoring.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../services/media_picker.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'phone_number_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final s = S.of(context);
    final ok = await showConfirmDialog(context, question: s.logOutQuestion, actionLabel: s.logOutShort);
    if (!ok || !context.mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    context.read<AuthBloc>().add(const AuthLogoutRequested());
  }

  Future<void> _changePhoto(BuildContext context) async {
    final s = S.of(context);
    final bloc = context.read<ProfileBloc>();
    final picker = context.read<MediaPicker>();
    var presetsChosen = false;
    final source = await showMediaSourceSheet(
      context,
      extra: Builder(
        builder: (sheet) => ListTile(
          leading: const Icon(Icons.link_rounded, color: AppPalette.green),
          title: Text(s.presetOrLink, style: TextStyle(color: sheet.palette.text)),
          onTap: () {
            presetsChosen = true;
            Navigator.of(sheet).pop();
          },
        ),
      ),
    );
    if (!context.mounted) return;
    if (source != null) {
      // Фото з пристрою → ProfileBloc → Firebase Storage → посилання в Firestore.
      final path = await picker.pickImage(source);
      if (path == null || !context.mounted) return;
      bloc.add(ProfileAvatarPicked(path, source: source.name));
      return;
    }
    if (!presetsChosen) return;
    final picked = await showAvatarPicker(context, current: bloc.state.user?.photoUrl);
    if (picked == null || !context.mounted) return;
    bloc.add(
      ProfilePhotoChanged(
        picked.isEmpty ? null : picked,
        source: kPresetAvatars.contains(picked) ? 'preset' : (picked.isEmpty ? 'removed' : 'url'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    // Consumer-підхід BLoC: перебудовуються лише ті частини, що читають стан.
    final user = context.select((ProfileBloc b) => b.state.user);
    final uploadProgress = context.select((ProfileBloc b) => b.state.uploadProgress);
    final settings = context.watch<SettingsCubit>();
    final config = context.read<AppConfig>();
    if (user == null) return const SizedBox.shrink();

    return BlocListener<ProfileBloc, ProfileState>(
      listenWhen: (prev, next) =>
          prev.status == ProfileStatus.saving &&
              next.status != ProfileStatus.saving &&
              prev.user?.photoUrl != next.user?.photoUrl ||
          next.status == ProfileStatus.failure && prev.status == ProfileStatus.saving,
      listener: (context, state) => state.status == ProfileStatus.failure
          ? showToast(context, s.saveFailed, kind: ToastKind.error)
          : showToast(context, s.photoUpdated, kind: ToastKind.success),
      child: Stack(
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
                            child: user.photoUrl == null
                                ? _Initials(user.initials, dark: settings.state.darkTheme)
                                : Image.network(
                                    user.photoUrl!,
                                    width: 84,
                                    height: 84,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => _Initials(user.initials, dark: settings.state.darkTheme),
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
                  if (uploadProgress != null) ...[
                    const SizedBox(height: 10),
                    Center(
                      child: SizedBox(
                        width: 120,
                        child: LinearProgressIndicator(value: uploadProgress, color: AppPalette.green),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    user.fullName,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: p.muted),
                  ),
                  const SizedBox(height: 34),
                  _SectionTitle(s.account),
                  _SettingsTile(
                    title: s.editProfile,
                    onTap: () =>
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                  ),
                  const SizedBox(height: 12),
                  _SettingsTile(title: s.myPhone, onTap: () => showPhoneDialog(context)),
                  const SizedBox(height: 12),
                  _SettingsTile(
                    title: s.changePhoneNumber,
                    onTap: () =>
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PhoneNumberScreen())),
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
                    trailing: AppToggle(
                      value: settings.state.statusNotifications,
                      onChanged: settings.setStatusNotifications,
                    ),
                    onTap: () => settings.setStatusNotifications(!settings.state.statusNotifications),
                  ),
                  const SizedBox(height: 12),
                  _SettingsTile(
                    title: s.darkTheme,
                    trailing: AppToggle(value: settings.state.darkTheme, onChanged: settings.setDarkTheme),
                    onTap: () => settings.setDarkTheme(!settings.state.darkTheme),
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
      ),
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
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: context.palette.hint),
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
