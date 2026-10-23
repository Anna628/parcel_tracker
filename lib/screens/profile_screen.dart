import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../state/app_state.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'phone_number_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final s = S.of(context);
    final ok = await showConfirmDialog(context, question: s.logOutQuestion, actionLabel: s.logOutShort);
    if (ok && context.mounted) await AppScope.read(context).logout();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    final state = AppScope.of(context);
    final user = state.user;
    if (user == null) return const SizedBox.shrink();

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
                  child: Container(
                    width: 84,
                    height: 84,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.avatarBackground,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppPalette.chipBorder),
                    ),
                    child: Text(
                      user.initials,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: state.darkTheme ? AppPalette.chipBorder : AppPalette.greenDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  user.fullName,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text),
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
