import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/sign_up_bloc.dart';
import '../l10n/strings.dart';
import '../services/auth_repository.dart';
import '../services/local_storage.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';
import 'auth_layout.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => SignUpBloc(auth: context.read<AuthRepository>(), storage: context.read<LocalStorage>()),
        child: const _SignUpView(),
      );
}

class _SignUpView extends StatefulWidget {
  const _SignUpView();

  @override
  State<_SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<_SignUpView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _remember = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<SignUpBloc>().add(SignUpSubmitted(
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
          remember: _remember,
        ));
  }

  void _onState(BuildContext context, SignUpState state) {
    final s = S.of(context);
    switch (state) {
      case SignUpSuccess(:final google):
        showToast(context, google ? s.welcomeBack : s.accountCreated, kind: ToastKind.success);
        // Головний екран уже під нами — закриваємо стек авторизації.
        Navigator.of(context).popUntil((r) => r.isFirst);
      case SignUpError(:final error):
        showToast(context, s.authError(error), kind: ToastKind.error);
      case SignUpInitial() || SignUpLoading():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignUpBloc, SignUpState>(
      listener: _onState,
      builder: (context, state) => _buildForm(context, state),
    );
  }

  Widget _buildForm(BuildContext context, SignUpState state) {
    final s = S.of(context);
    final loading = state is SignUpLoading && !state.google;
    final googleLoading = state is SignUpLoading && state.google;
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
          loading: loading,
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 1.44),
          onPressed: googleLoading ? null : _submit,
        ),
        const SizedBox(height: 16),
        OrDivider(s.or),
        const SizedBox(height: 16),
        GoogleButton(
          label: s.continueWithGoogle,
          loading: googleLoading,
          onPressed: loading ? () {} : () => context.read<SignUpBloc>().add(const SignUpWithGoogleRequested()),
        ),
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
