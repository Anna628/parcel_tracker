import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/auth_repository.dart';
import 'package:provider/provider.dart';

import '../state/auth_model.dart';
import '../widgets/common.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final s = S.of(context);
    final state = context.read<AuthModel>();
    setState(() => _saving = true);
    try {
      await state.changePassword(_current.text, _next.text);
      if (!mounted) return;
      showToast(context, s.passwordChanged, kind: ToastKind.success);
      Navigator.of(context).pop();
    } on AuthFailure catch (e) {
      if (!mounted) return;
      showToast(context, s.authError(e.error), kind: ToastKind.error);
      // Сеанс застарів: Firebase вимагає увійти знову — виходимо на екран входу.
      if (e.error == AuthError.requiresRecentLogin) {
        Navigator.of(context).popUntil((r) => r.isFirst);
        await state.logout();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                      loading: _saving,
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
