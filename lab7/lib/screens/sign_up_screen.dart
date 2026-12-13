import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/auth_repository.dart';
import 'package:provider/provider.dart';

import '../state/auth_model.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';
import 'auth_layout.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _remember = false;
  bool _loading = false;
  bool _googleLoading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _closeAuthStack() {
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  bool get _busy => _loading || _googleLoading;

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final s = S.of(context);
    setState(() => _loading = true);
    try {
      await context.read<AuthModel>()
          .register(_name.text.trim(), _email.text.trim(), _password.text, remember: _remember);
      if (!mounted) return;
      showToast(context, s.accountCreated, kind: ToastKind.success);
      _closeAuthStack();
    } on AuthFailure catch (e) {
      if (mounted) showToast(context, s.authError(e.error), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    if (_busy) return;
    final s = S.of(context);
    setState(() => _googleLoading = true);
    try {
      await context.read<AuthModel>().loginWithGoogle();
      if (!mounted) return;
      showToast(context, s.welcomeBack, kind: ToastKind.success);
      _closeAuthStack();
    } on AuthFailure catch (e) {
      if (mounted) showToast(context, s.authError(e.error), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    String? passwordRule(String? v) => (v == null || v.isEmpty)
        ? s.required
        : v.length < 6
            ? s.shortPassword
            : null;

    return AuthLayout(
      bottomBoxOffset: -122,
      topSpace: 24,
      bottomSpace: 24,
      children: [
        AuthTitle(title: s.signUp, subtitle: s.signUpSubtitle),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabeledField(
                  label: s.fullName,
                  child: AppTextField(
                    controller: _name,
                    thinBorder: true,
                    icon: const Icon(Icons.person_outline_rounded),
                    hint: 'John Doe',
                    fontSize: 12,
                    letterSpacing: 1.2,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    validator: (v) => (v == null || v.trim().isEmpty) ? s.nameRequired : null,
                  ),
                ),
                const SizedBox(height: 0),
                LabeledField(
                  label: s.email,
                  child: AppTextField(
                    controller: _email,
                    thinBorder: true,
                    icon: const Icon(Icons.mail_outline_rounded),
                    hint: 'noname@gmail.com',
                    fontSize: 12,
                    letterSpacing: 1.2,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: (v) => validateEmail(v, requiredMsg: s.required, invalidMsg: s.invalidEmail),
                  ),
                ),
                const SizedBox(height: 0),
                LabeledField(
                  label: s.password,
                  child: AppTextField(
                    controller: _password,
                    thinBorder: true,
                    obscure: true,
                    icon: const Icon(Icons.lock_outline_rounded),
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: passwordRule,
                  ),
                ),
                const SizedBox(height: 0),
                LabeledField(
                  label: s.confirmPassword,
                  child: AppTextField(
                    controller: _confirm,
                    thinBorder: true,
                    obscure: true,
                    icon: const Icon(Icons.lock_outline_rounded),
                    textInputAction: TextInputAction.done,
                    validator: (v) => passwordRule(v) ?? (v != _password.text ? s.passwordsMismatch : null),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 0),
        Align(
          alignment: Alignment.centerLeft,
          child: RememberMe(value: _remember, onChanged: (v) => setState(() => _remember = v), label: s.rememberMe),
        ),
        const SizedBox(height: 26),
        GradientButton(
          label: s.signUpButton,
          gradient: AppPalette.authButtonGradient,
          loading: _loading,
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 1.44),
          onPressed: _googleLoading ? null : _submit,
        ),
        const SizedBox(height: 16),
        OrDivider(s.or),
        const SizedBox(height: 16),
        GoogleButton(label: s.continueWithGoogle, loading: _googleLoading, onPressed: _loading ? () {} : _google),
        const SizedBox(height: 22),
        AuthSwitchLink(
          text: s.haveAccount,
          link: s.logInLink,
          onTap: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}
