import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/parcel.dart';
import '../services/api_stubs.dart';
import '../services/media_picker.dart';
import '../state/parcel_editor_model.dart';
import '../state/parcels_model.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';

/// Екран створення ([parcel] == null) або редагування посилки.
/// Стан збереження веде [ParcelEditorModel], створений через ChangeNotifierProvider.
class AddParcelScreen extends StatelessWidget {
  const AddParcelScreen({super.key, this.parcel});

  final Parcel? parcel;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) => ParcelEditorModel(context.read<ParcelsModel>(), initial: parcel),
        child: const _ParcelForm(),
      );
}

class _ParcelForm extends StatefulWidget {
  const _ParcelForm();

  @override
  State<_ParcelForm> createState() => _ParcelFormState();
}

class _ParcelFormState extends State<_ParcelForm> {
  final _formKey = GlobalKey<FormState>();
  final _picker = MediaPicker();
  late final ParcelEditorModel _editor = context.read<ParcelEditorModel>();
  late final _name = TextEditingController(text: _editor.initial?.name);
  late final _tracking = TextEditingController(text: _editor.initial?.trackingNumber);
  late final _notes = TextEditingController(text: _editor.initial?.notes);
  late Carrier? _carrier = _editor.initial?.carrier;
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _editor.addListener(_onEditorChanged);
  }

  @override
  void dispose() {
    _editor.removeListener(_onEditorChanged);
    _name.dispose();
    _tracking.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Одноразові дії у відповідь на зміну стану (як BlocListener):
  /// успіх — повідомлення й повернення назад, помилка — повідомлення.
  void _onEditorChanged() {
    if (!mounted) return;
    final s = S.of(context);
    switch (_editor.status) {
      case EditorStatus.success:
        showToast(context, _editor.isEditing ? s.parcelUpdated : s.parcelAdded, kind: ToastKind.success);
        Navigator.of(context).pop();
      case EditorStatus.error:
        showToast(context, s.saveFailed, kind: ToastKind.error);
      case EditorStatus.idle || EditorStatus.saving:
        break;
    }
  }

  Future<void> _addPhoto() async {
    final s = S.of(context);
    final source = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(s.takePhoto),
              onTap: () => Navigator.pop(sheet, true),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(s.chooseFromGallery),
              onTap: () => Navigator.pop(sheet, false),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final file = await _picker.pickImage(camera: source);
      if (file == null || !mounted) return;
      _editor.setPhoto(file);
      showToast(context, s.photoAdded, kind: ToastKind.success);
    } catch (_) {
      if (mounted) showToast(context, s.imageLoadFailed, kind: ToastKind.error);
    }
  }

  Future<void> _scan() async {
    final s = S.of(context);
    setState(() => _scanning = true);
    final code = await DeviceStubs.scanBarcode();
    if (!mounted) return;
    setState(() {
      _tracking.text = code;
      _carrier ??= Carrier.novaPoshta;
      _scanning = false;
    });
    showToast(context, s.stubCamera);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final notes = _notes.text.trim();
    _editor.save(
      name: _name.text.trim(),
      trackingNumber: _tracking.text.replaceAll(' ', ''),
      carrier: _carrier!,
      notes: notes.isEmpty ? null : notes,
    );
  }

  Future<void> _pickCarrier(FormFieldState<Carrier> field) async {
    FocusScope.of(context).unfocus();
    final picked = await showModalBottomSheet<Carrier>(
      context: context,
      backgroundColor: context.palette.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _CarrierSheet(selected: _carrier),
    );
    if (picked != null) {
      setState(() => _carrier = picked);
      field.didChange(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    final editor = context.watch<ParcelEditorModel>();
    final saving = editor.status == EditorStatus.saving;
    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: [
          const DecorBox(left: -94, bottom: -123, angle: 180, flipY: true),
          const DecorBox(right: -145, top: -168, angle: -124.72),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 140),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ScreenHeader(title: editor.isEditing ? s.editParcel : s.addNewParcel),
                    const SizedBox(height: 25),
                    LabeledField(
                      label: s.parcelName,
                      child: AppTextField(
                        controller: _name,
                        icon: const Icon(Icons.sell_rounded),
                        hint: s.parcelNameHint,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    const SizedBox(height: 22),
                    LabeledField(
                      label: s.trackingNumber,
                      child: AppTextField(
                        controller: _tracking,
                        icon: const Icon(Icons.barcode_reader),
                        hint: s.trackingNumberHint,
                        textInputAction: TextInputAction.next,
                        validator: (v) {
                          final t = (v ?? '').replaceAll(' ', '');
                          if (t.isEmpty) return s.required;
                          if (t.length < 8) return s.trackingNumberHint;
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    LabeledField(
                      label: s.carrierLabel,
                      child: FormField<Carrier>(
                        initialValue: _carrier,
                        validator: (v) => v == null ? s.required : null,
                        builder: (field) => _CarrierSelector(
                          carrier: _carrier,
                          hint: s.selectCarrier,
                          label: _carrier == null ? null : s.carrier(_carrier!),
                          errorText: field.errorText,
                          onTap: () => _pickCarrier(field),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    LabeledField(
                      label: s.notes,
                      child: AppTextField(
                        controller: _notes,
                        icon: const Icon(Icons.sticky_note_2_outlined),
                        hint: s.notesHint,
                        maxLines: 4,
                        keyboardType: TextInputType.multiline,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (editor.photo != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(File(editor.photo!.path), height: 160, fit: BoxFit.cover),
                      ),
                      const SizedBox(height: 12),
                    ],
                    OutlineActionButton(
                      label: editor.hasPhoto ? s.changePhoto : s.addPhoto,
                      icon: Icon(editor.hasPhoto ? Icons.check_circle_rounded : Icons.crop_free_rounded),
                      color: editor.hasPhoto ? AppPalette.green : null,
                      height: 59,
                      onPressed: saving ? null : _addPhoto,
                    ),
                    const SizedBox(height: 16),
                    GradientButton(
                      label: editor.isEditing ? s.saveChanges : s.addParcel,
                      height: 59,
                      loading: saving,
                      gradient: const LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Color(0xFF30980E), Color(0xFF0B5607)],
                      ),
                      onPressed: _submit,
                    ),
                    if (!editor.isEditing) ...[
                      const SizedBox(height: 16),
                      OutlineActionButton(
                        label: _scanning ? s.scanning : s.scanTracking,
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        fontSize: 15,
                        height: 54,
                        onPressed: _scanning ? null : _scan,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CarrierSelector extends StatelessWidget {
  const _CarrierSelector({
    required this.carrier,
    required this.hint,
    required this.label,
    required this.errorText,
    required this.onTap,
  });

  final Carrier? carrier;
  final String hint;
  final String? label;
  final String? errorText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              border: Border.all(color: errorText != null ? AppPalette.danger : p.fieldBorder),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                if (carrier?.logoAsset != null)
                  CarrierLogo(carrier!, size: 20)
                else
                  Icon(Icons.local_shipping_rounded, size: 20, color: p.text),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label ?? hint,
                    style: TextStyle(fontSize: 13, color: label == null ? p.hint : p.text),
                  ),
                ),
                Icon(Icons.keyboard_arrow_down_rounded, color: p.text),
              ],
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(left: 14, top: 6),
            child: Text(errorText!, style: const TextStyle(fontSize: 11, color: AppPalette.danger)),
          ),
      ],
    );
  }
}

class _CarrierSheet extends StatelessWidget {
  const _CarrierSheet({required this.selected});
  final Carrier? selected;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(s.selectCarrier, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
          const SizedBox(height: 8),
          for (final c in Carrier.values)
            ListTile(
              leading: CarrierLogo(c, size: 32),
              title: Text(s.carrier(c), style: TextStyle(color: p.text)),
              trailing: c == selected ? const Icon(Icons.check_circle_rounded, color: AppPalette.green) : null,
              onTap: () => Navigator.of(context).pop(c),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
