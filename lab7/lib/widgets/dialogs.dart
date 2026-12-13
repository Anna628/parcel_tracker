import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../l10n/strings.dart';
import '../screens/phone_number_screen.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/settings_cubit.dart';
import '../services/local_storage.dart';
import '../services/media_picker.dart';
import '../theme/app_palette.dart';

/// Модалка з макета: заголовок по центру + кругла кнопка закриття праворуч.
class _ModalCard extends StatelessWidget {
  const _ModalCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18),
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 32,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: p.text),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Material(
                      color: p.iconBackground,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: SizedBox.square(
                          dimension: 32,
                          child: Icon(Icons.close_rounded, size: 16, color: p.text),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            child,
          ],
        ),
      ),
    );
  }
}

Future<void> showLanguageDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      final settings = context.watch<SettingsCubit>();
      final s = S.of(context);
      return _ModalCard(
        title: s.interfaceLanguage,
        child: Column(
          children: [
            _LanguageOption(
              title: 'Українська',
              selected: settings.state.language == AppLanguage.uk,
              onTap: () => settings.setLanguage(AppLanguage.uk),
            ),
            const SizedBox(height: 14),
            _LanguageOption(
              title: 'English',
              subtitle: 'English (United States)',
              selected: settings.state.language == AppLanguage.en,
              onTap: () => settings.setLanguage(AppLanguage.en),
            ),
          ],
        ),
      );
    },
  );
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({required this.title, required this.selected, required this.onTap, this.subtitle});

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: selected ? p.greenIconBackground : p.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: selected ? AppPalette.green : p.borderLight, width: selected ? 1.5 : 1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: p.text),
                      ),
                      if (subtitle != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(subtitle!, style: TextStyle(fontSize: 12, color: p.muted)),
                        ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: selected ? AppPalette.primaryGradient : null,
                    border: selected ? null : Border.all(color: p.border, width: 1.5),
                  ),
                  child: selected ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showPhoneDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final s = S.of(dialogContext);
      final p = dialogContext.palette;
      final phone = dialogContext.select((ProfileBloc b) => b.state.user?.phone);
      return _ModalCard(
        title: s.yourPhoneNumber,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 59,
              padding: const EdgeInsets.symmetric(horizontal: 19),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: p.filledField,
                border: Border.all(color: p.borderLight),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                phone ?? s.noPhone,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: phone == null ? p.hint : p.muted),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(foregroundColor: AppPalette.green),
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PhoneNumberScreen()));
                },
                child: Text(s.changeNumber, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Вікно «Are you sure / you want to …?» з макета: зелена кнопка «Not Sure»
/// і обведена кнопка дії. Повертає true, якщо користувач підтвердив дію.
Future<bool> showConfirmDialog(BuildContext context, {required String question, required String actionLabel}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final s = S.of(dialogContext);
      final p = dialogContext.palette;
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 40,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 44),
                      child: Text(
                        s.areYouSure,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500, color: p.text),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Material(
                        color: p.iconBackground,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.of(dialogContext).pop(false),
                          child: SizedBox.square(
                            dimension: 40,
                            child: Icon(Icons.close_rounded, size: 20, color: p.text),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                question,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: p.muted),
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(
                    child: _PillButton(
                      label: s.notSure,
                      filled: true,
                      onTap: () => Navigator.of(dialogContext).pop(false),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: _PillButton(
                      label: actionLabel,
                      filled: false,
                      onTap: () => Navigator.of(dialogContext).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}

class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.filled, required this.onTap});

  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF22A80A);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: filled ? BorderSide.none : const BorderSide(color: green, width: 1.5),
    );
    return Material(
      color: filled ? green : Colors.transparent,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Center(
            child: Text(
              label,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: filled ? Colors.white : green),
            ),
          ),
        ),
      ),
    );
  }
}

/// Готові аватари з HTTPS-посиланнями (завантаження власних файлів — у лабораторній №6).
const kPresetAvatars = [
  'https://api.dicebear.com/9.x/thumbs/png?seed=Parcel&size=256',
  'https://api.dicebear.com/9.x/thumbs/png?seed=Courier&size=256',
  'https://api.dicebear.com/9.x/thumbs/png?seed=Lviv&size=256',
  'https://api.dicebear.com/9.x/notionists/png?seed=Anna&size=256',
  'https://api.dicebear.com/9.x/notionists/png?seed=Box&size=256',
  'https://api.dicebear.com/9.x/notionists/png?seed=Track&size=256',
];

/// Вибір фото профілю. Повертає обране посилання, '' — видалити фото, null — скасовано.
Future<String?> showAvatarPicker(BuildContext context, {String? current}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _AvatarPicker(current: current),
  );
}

class _AvatarPicker extends StatefulWidget {
  const _AvatarPicker({this.current});
  final String? current;

  @override
  State<_AvatarPicker> createState() => _AvatarPickerState();
}

class _AvatarPickerState extends State<_AvatarPicker> {
  late String? _selected = widget.current;
  final _url = TextEditingController();
  String? _urlError;
  bool _previewFailed = false;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  void _applyUrl(S s) {
    final text = _url.text.trim();
    final uri = Uri.tryParse(text);
    setState(() {
      _previewFailed = false;
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        _urlError = s.invalidImageUrl;
      } else {
        _urlError = null;
        _selected = text;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    return _ModalCard(
      title: s.profilePhoto,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: p.avatarBackground,
              child: _selected == null || _selected!.isEmpty
                  ? Icon(Icons.person_rounded, size: 44, color: p.hint)
                  : ClipOval(
                      child: Image.network(
                        _selected!,
                        width: 88,
                        height: 88,
                        fit: BoxFit.cover,
                        loadingBuilder: (_, child, progress) => progress == null
                            ? child
                            : const SizedBox.square(
                                dimension: 24,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppPalette.green),
                              ),
                        errorBuilder: (_, _, _) {
                          if (!_previewFailed) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) setState(() => _previewFailed = true);
                            });
                          }
                          return Icon(Icons.broken_image_outlined, size: 36, color: p.hint);
                        },
                      ),
                    ),
            ),
          ),
          if (_previewFailed) ...[
            const SizedBox(height: 6),
            Text(
              s.imageLoadFailed,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppPalette.danger),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            s.chooseAvatar,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (final url in kPresetAvatars)
                GestureDetector(
                  onTap: () => setState(() {
                    _selected = url;
                    _previewFailed = false;
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _selected == url ? AppPalette.green : Colors.transparent, width: 2.5),
                    ),
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: p.avatarBackground,
                      backgroundImage: NetworkImage(url),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            s.ownImageUrl,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            onSubmitted: (_) => _applyUrl(s),
            style: TextStyle(fontSize: 13, color: p.text),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'https://…',
              errorText: _urlError,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              suffixIcon: TextButton(onPressed: () => _applyUrl(s), child: Text(s.preview)),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              if (widget.current != null && widget.current!.isNotEmpty)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppPalette.dangerSoft),
                  onPressed: () => Navigator.of(context).pop(''),
                  child: Text(s.removePhoto),
                ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppPalette.green),
                onPressed: _selected == null || _selected!.isEmpty || _previewFailed || _selected == widget.current
                    ? null
                    : () => Navigator.of(context).pop(_selected),
                child: Text(s.save),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Нижня панель «Камера / Галерея». Повертає null, якщо закрили без вибору.
Future<MediaSource?> showMediaSourceSheet(BuildContext context, {Widget? extra}) {
  final s = S.of(context);
  return showModalBottomSheet<MediaSource>(
    context: context,
    backgroundColor: context.palette.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: AppPalette.green),
            title: Text(s.takePhoto, style: TextStyle(color: context.palette.text)),
            onTap: () => Navigator.of(context).pop(MediaSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: AppPalette.green),
            title: Text(s.fromGallery, style: TextStyle(color: context.palette.text)),
            onTap: () => Navigator.of(context).pop(MediaSource.gallery),
          ),
          ?extra,
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
