import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/change_password_cubit.dart';
import '../l10n/strings.dart';
import '../services/auth_repository.dart';
import '../widgets/common.dart';

class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => ChangePasswordCubit(context.read<AuthRepository>()),
        child: const _ChangePasswordView(),
      );
}

class _ChangePasswordView extends StatefulWidget {
  const _ChangePasswordView();

  @override
  State<_ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<_ChangePasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<ChangePasswordCubit>().submit(current: _current.text, next: _next.text);
  }

  void _onState(BuildContext context, ChangePasswordState state) {
    final s = S.of(context);
    if (state.status == ChangePasswordStatus.success) {
      showToast(context, s.passwordChanged, kind: ToastKind.success);
      Navigator.of(context).pop();
    } else if (state.status == ChangePasswordStatus.failure) {
      showToast(context, s.authError(state.error!), kind: ToastKind.error);
      // Сеанс застарів: Firebase вимагає увійти знову — виходимо на екран входу.
      if (state.error == AuthError.requiresRecentLogin) {
        Navigator.of(context).popUntil((r) => r.isFirst);
        context.read<AuthBloc>().add(const AuthLogoutRequested());
      }
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<ChangePasswordCubit, ChangePasswordState>(
        listener: _onState,
        child: _buildForm(context),
      );

  Widget _buildForm(BuildContext context) {
    final s = S.of(context);
    String? rule(String? v) => (v == null || v.isEmpty)
        ? s.required
        : v.length < 6
            ? s.shortPassword
            : null;

    return Scaffold(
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
                    ScreenHeader(title: s.changePassword, chevron: true),
                    const SizedBox(height: 36),
                    LabeledField(
                      label: s.currentPassword,
                      child: AppTextField(
                        controller: _current,
                        obscure: true,
                        icon: const Icon(Icons.lock_outline_rounded),
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.password],
                        validator: (v) => (v == null || v.isEmpty) ? s.required : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    LabeledField(
                      label: s.newPassword,
                      child: AppTextField(
                        controller: _next,
                        obscure: true,
                        icon: const Icon(Icons.lock_reset_rounded),
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (v) => rule(v) ?? (v == _current.text ? s.sameAsCurrent : null),
                      ),
                    ),
                    const SizedBox(height: 2),
                    LabeledField(
                      label: s.confirmPassword,
                      child: AppTextField(
                        controller: _confirm,
                        obscure: true,
                        icon: const Icon(Icons.lock_reset_rounded),
                        textInputAction: TextInputAction.done,
                        validator: (v) => rule(v) ?? (v != _next.text ? s.passwordsMismatch : null),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GradientButton(
                      label: s.save,
                      height: 54,
                      radius: 16,
                      loading: context.select(
                        (ChangePasswordCubit c) => c.state.status == ChangePasswordStatus.saving,
                      ),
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
    );
  }
}
