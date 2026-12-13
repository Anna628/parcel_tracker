import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/auth_repository.dart';
import 'package:provider/provider.dart';

import '../state/auth_model.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';
import 'auth_layout.dart';
import 'sign_up_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = false;
  bool _loading = false;
  bool _googleLoading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _busy => _loading || _googleLoading;

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final s = S.of(context);
    setState(() => _loading = true);
    try {
      await context.read<AuthModel>().login(_email.text.trim(), _password.text, remember: _remember);
      if (mounted) showToast(context, s.welcomeBack, kind: ToastKind.success);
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
      if (mounted) showToast(context, s.welcomeBack, kind: ToastKind.success);
    } on AuthFailure catch (e) {
      if (mounted) showToast(context, s.authError(e.error), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  Future<void> _forgot() async {
    if (_busy) return;
    final s = S.of(context);
    if (validateEmail(_email.text, requiredMsg: '', invalidMsg: '') != null) {
      showToast(context, s.enterEmailFirst, kind: ToastKind.error);
      return;
    }
    try {
      await context.read<AuthModel>().sendPasswordReset(_email.text.trim());
      if (mounted) showToast(context, s.resetSent, kind: ToastKind.success);
    } on AuthFailure catch (e) {
      if (mounted) showToast(context, s.authError(e.error), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    return AuthLayout(
      children: [
        AuthTitle(title: s.login, subtitle: s.loginSubtitle),
        const SizedBox(height: 35),
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                const SizedBox(height: 4),
                LabeledField(
                  label: s.password,
                  child: AppTextField(
                    controller: _password,
                    thinBorder: true,
                    obscure: true,
                    icon: const Icon(Icons.lock_outline_rounded),
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    validator: (v) => (v == null || v.isEmpty)
                        ? s.required
                        : v.length < 6
                            ? s.shortPassword
                            : null,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 0),
        Row(
          children: [
            RememberMe(value: _remember, onChanged: (v) => setState(() => _remember = v), label: s.rememberMe),
            const Spacer(),
            GestureDetector(
              onTap: _forgot,
              child: Text(
                s.forgotPassword,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.68, color: p.text),
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        GradientButton(
          label: s.loginButton,
          gradient: AppPalette.authButtonGradient,
          loading: _loading,
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 1.44),
          onPressed: _googleLoading ? null : _submit,
        ),
        const SizedBox(height: 26),
        OrDivider(s.or),
        const SizedBox(height: 26),
        GoogleButton(label: s.continueWithGoogle, loading: _googleLoading, onPressed: _loading ? () {} : _google),
        const SizedBox(height: 22),
        AuthSwitchLink(
          text: s.noAccount,
          link: s.signUpLink,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SignUpScreen())),
        ),
      ],
    );
  }
}
