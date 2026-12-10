import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/profile_bloc.dart';
import '../l10n/strings.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';

/// Редагування профілю: ім'я користувача. Збереженням керує ProfileBloc.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: context.read<ProfileBloc>().state.user?.fullName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<ProfileBloc>().add(ProfileNameChanged(_name.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    final user = context.select((ProfileBloc b) => b.state.user);

    return BlocListener<ProfileBloc, ProfileState>(
      listenWhen: (prev, next) => prev.status == ProfileStatus.saving && next.status != ProfileStatus.saving,
      listener: (context, state) {
        if (state.status == ProfileStatus.saved) {
          showToast(context, s.nameUpdated, kind: ToastKind.success);
          Navigator.of(context).pop();
        } else if (state.status == ProfileStatus.failure) {
          showToast(context, state.error == null ? s.saveFailed : s.authError(state.error!), kind: ToastKind.error);
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            const DecorBox(right: -74, top: -42, width: 200, height: 150, angle: -20, opacity: 0.9),
            const DecorBox(left: -80, bottom: 10, width: 220, height: 160, angle: 20, opacity: 0.9),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 180),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ScreenHeader(title: s.editProfile, chevron: true),
                      const SizedBox(height: 36),
                      LabeledField(
                        label: s.fullName,
                        child: AppTextField(
                          controller: _name,
                          icon: const Icon(Icons.person_outline_rounded),
                          textInputAction: TextInputAction.done,
                          validator: (v) => (v == null || v.trim().isEmpty) ? s.nameRequired : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      LabeledField(
                        label: s.email,
                        child: Container(
                          height: 54,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: p.filledField,
                            border: Border.all(color: p.borderLight),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(user?.email ?? '', style: TextStyle(fontSize: 14, color: p.muted)),
                        ),
                      ),
                      const SizedBox(height: 24),
                      GradientButton(
                        label: s.save,
                        height: 54,
                        radius: 16,
                        loading: context.select((ProfileBloc b) => b.state.status == ProfileStatus.saving),
                        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.375),
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
