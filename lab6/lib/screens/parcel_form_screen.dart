import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/parcel_form_blocs.dart';
import '../l10n/strings.dart';
import '../models/parcel.dart';
import '../services/device_stubs.dart';
import '../services/file_storage_repository.dart';
import '../services/media_picker.dart';
import '../services/parcels_repository.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';

/// Екран створення (parcel == null) або редагування посилки.
/// Створенням керує CreateParcelBloc, редагуванням — UpdateParcelBloc.
class ParcelFormScreen extends StatelessWidget {
  const ParcelFormScreen({super.key, this.parcel});

  final Parcel? parcel;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<ParcelsRepository>();
    final files = context.read<FileStorageRepository>();
    final uid = context.read<AuthBloc>().state.user!.uid;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => CreateParcelBloc(repository: repository, files: files, uid: uid),
        ),
        BlocProvider(
          create: (_) => UpdateParcelBloc(repository: repository, files: files, uid: uid),
        ),
      ],
      child: _ParcelFormView(parcel: parcel),
    );
  }
}

class _ParcelFormView extends StatefulWidget {
  const _ParcelFormView({this.parcel});

  final Parcel? parcel;

  @override
  State<_ParcelFormView> createState() => _ParcelFormViewState();
}

class _ParcelFormViewState extends State<_ParcelFormView> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.parcel?.name);
  late final _tracking = TextEditingController(text: widget.parcel?.trackingNumber);
  late final _notes = TextEditingController(text: widget.parcel?.notes);
  late final _from = TextEditingController(text: widget.parcel?.from);
  late final _to = TextEditingController(text: widget.parcel?.to);
  late Carrier? _carrier = widget.parcel?.carrier;
  late ParcelStatus _status = widget.parcel?.status ?? ParcelStatus.accepted;
  late DateTime? _delivery = widget.parcel?.estimatedDelivery;
  late String? _photo = widget.parcel?.photoPath;
  bool _photoLoading = false;
  bool _scanning = false;

  bool get _isEdit => widget.parcel != null;

  @override
  void dispose() {
    _name.dispose();
    _tracking.dispose();
    _notes.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  String? _trimOrNull(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  /// Фото з камери або галереї (image_picker). У хмару файл потрапить
  /// лише після натискання «Зберегти» — це робить CreateParcelBloc / UpdateParcelBloc.
  Future<void> _addPhoto() async {
    final s = S.of(context);
    final picker = context.read<MediaPicker>();
    final source = await showMediaSourceSheet(context);
    if (source == null || !mounted) return;
    setState(() => _photoLoading = true);
    try {
      final path = await picker.pickImage(source);
      if (!mounted) return;
      if (path != null) {
        setState(() => _photo = path);
        showToast(context, s.photoAdded, kind: ToastKind.success);
      }
    } catch (_) {
      if (mounted) showToast(context, s.photoPickFailed, kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => _photoLoading = false);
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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _delivery ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _delivery = picked);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final draft = ParcelDraft(
      name: _name.text.trim(),
      trackingNumber: _tracking.text.replaceAll(' ', ''),
      carrier: _carrier!,
      status: _status,
      notes: _trimOrNull(_notes),
      from: _trimOrNull(_from),
      to: _trimOrNull(_to),
      estimatedDelivery: _delivery,
      photoPath: _photo,
    );
    if (_isEdit) {
      context.read<UpdateParcelBloc>().add(UpdateParcelSubmitted(original: widget.parcel!, draft: draft));
    } else {
      context.read<CreateParcelBloc>().add(CreateParcelSubmitted(draft));
    }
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
    // Реакція на результат збереження: повідомлення та повернення назад.
    return MultiBlocListener(
      listeners: [
        BlocListener<CreateParcelBloc, CreateParcelState>(
          listener: (context, state) {
            if (state is ParcelCreateSuccess) {
              showToast(context, s.parcelAdded, kind: ToastKind.success);
              Navigator.of(context).pop();
            } else if (state is ParcelCreateError) {
              showToast(context, s.saveFailed, kind: ToastKind.error);
            }
          },
        ),
        BlocListener<UpdateParcelBloc, UpdateParcelState>(
          listener: (context, state) {
            if (state is ParcelUpdateSuccess) {
              showToast(context, s.parcelUpdated, kind: ToastKind.success);
              Navigator.of(context).pop();
            } else if (state is ParcelUpdateError) {
              showToast(context, s.saveFailed, kind: ToastKind.error);
            }
          },
        ),
      ],
      child: _buildForm(context),
    );
  }

  Widget _buildForm(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    final createState = context.watch<CreateParcelBloc>().state;
    final updateState = context.watch<UpdateParcelBloc>().state;
    final saving = createState is ParcelCreating || updateState is ParcelUpdating;
    final progress = switch ((createState, updateState)) {
      (ParcelCreating(:final uploadProgress), _) => uploadProgress,
      (_, ParcelUpdating(:final uploadProgress)) => uploadProgress,
      _ => null,
    };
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
                    ScreenHeader(title: _isEdit ? s.editParcel : s.addNewParcel),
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
                    if (_isEdit) ...[
                      const SizedBox(height: 22),
                      LabeledField(
                        label: s.statusLabel,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final st in ParcelStatus.values)
                              ChoiceChip(
                                label: Text(s.status(st)),
                                selected: _status == st,
                                selectedColor: AppPalette.green.withValues(alpha: 0.2),
                                onSelected: (_) => setState(() => _status = st),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: LabeledField(
                              label: s.fromLabel,
                              child: AppTextField(
                                controller: _from,
                                icon: const Icon(Icons.trip_origin_rounded),
                                hint: s.cityHint,
                                textInputAction: TextInputAction.next,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: LabeledField(
                              label: s.toLabel,
                              child: AppTextField(
                                controller: _to,
                                icon: const Icon(Icons.location_on_rounded),
                                hint: s.cityHint,
                                textInputAction: TextInputAction.next,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      LabeledField(
                        label: s.deliveryDate,
                        child: OutlineActionButton(
                          label: _delivery == null ? s.pickDate : s.date(_delivery!),
                          icon: const Icon(Icons.calendar_month_rounded),
                          height: 54,
                          onPressed: _pickDate,
                        ),
                      ),
                    ],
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
                    if (_photo != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 160,
                          color: p.avatarBackground,
                          padding: const EdgeInsets.all(12),
                          child: ParcelPhoto(_photo!, fit: BoxFit.contain),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: AppPalette.danger),
                          onPressed: () => setState(() => _photo = null),
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: Text(s.removePhotoShort),
                        ),
                      ),
                    ],
                    OutlineActionButton(
                      label: _photo == null ? s.addPhoto : s.photoAdded,
                      icon: Icon(_photo == null ? Icons.crop_free_rounded : Icons.check_circle_rounded),
                      color: _photo == null ? null : AppPalette.green,
                      loading: _photoLoading,
                      height: 59,
                      onPressed: _addPhoto,
                    ),
                    const SizedBox(height: 16),
                    if (progress != null) ...[
                      Text(s.uploadingPhoto((progress * 100).round()), style: TextStyle(fontSize: 12, color: p.muted)),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: progress, color: AppPalette.green, minHeight: 6),
                      const SizedBox(height: 16),
                    ],
                    GradientButton(
                      label: _isEdit ? s.saveChanges : s.addParcel,
                      height: 59,
                      loading: saving,
                      gradient: const LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Color(0xFF30980E), Color(0xFF0B5607)],
                      ),
                      onPressed: _submit,
                    ),
                    if (!_isEdit) ...[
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
                  child: Text(label ?? hint, style: TextStyle(fontSize: 13, color: label == null ? p.hint : p.text)),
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
          Text(
            s.selectCarrier,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text),
          ),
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
