import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/login_bloc.dart';
import '../l10n/strings.dart';
import '../services/auth_repository.dart';
import '../services/local_storage.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';
import 'auth_layout.dart';
import 'sign_up_screen.dart';

/// Екран входу. LoginBloc живе лише поки відкритий цей екран.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => LoginBloc(auth: context.read<AuthRepository>(), storage: context.read<LocalStorage>()),
        child: const _LoginView(),
      );
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<LoginBloc>().add(
          LoginSubmitted(email: _email.text.trim(), password: _password.text, remember: _remember),
        );
  }

  void _forgot() {
    final s = S.of(context);
    if (validateEmail(_email.text, requiredMsg: '', invalidMsg: '') != null) {
      showToast(context, s.enterEmailFirst, kind: ToastKind.error);
      return;
    }
    context.read<LoginBloc>().add(PasswordResetRequested(_email.text.trim()));
  }

  /// Одноразові реакції на зміну стану — повідомлення користувачу.
  void _onState(BuildContext context, LoginState state) {
    final s = S.of(context);
    switch (state) {
      case LoginSuccess():
        showToast(context, s.welcomeBack, kind: ToastKind.success);
      case LoginError(:final error):
        showToast(context, s.authError(error), kind: ToastKind.error);
      case PasswordResetSent():
        showToast(context, s.resetSent, kind: ToastKind.success);
      case LoginInitial() || LoginLoading():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LoginBloc, LoginState>(
      listener: _onState,
      builder: (context, state) => _buildForm(context, state),
    );
  }

  Widget _buildForm(BuildContext context, LoginState state) {
    final s = S.of(context);
    final p = context.palette;
    final loading = state is LoginLoading && !state.google;
    final googleLoading = state is LoginLoading && state.google;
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
          loading: loading,
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 1.44),
          onPressed: googleLoading ? null : _submit,
        ),
        const SizedBox(height: 26),
        OrDivider(s.or),
        const SizedBox(height: 26),
        GoogleButton(
          label: s.continueWithGoogle,
          loading: googleLoading,
          onPressed: loading ? () {} : () => context.read<LoginBloc>().add(const LoginWithGoogleRequested()),
        ),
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
