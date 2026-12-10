import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/strings.dart';
import '../bloc/profile_bloc.dart';
import '../services/device_stubs.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';

class PhoneNumberScreen extends StatefulWidget {
  const PhoneNumberScreen({super.key});

  @override
  State<PhoneNumberScreen> createState() => _PhoneNumberScreenState();
}

class _PhoneNumberScreenState extends State<PhoneNumberScreen> {
  static const _resendSeconds = 60;

  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  Timer? _timer;
  int _secondsLeft = 0;
  bool _sending = false;
  bool _verifying = false;
  String? _sentTo;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  String get _digits => _phone.text.replaceAll(RegExp(r'\D'), '');
  String get _fullPhone => '+380 ${_phone.text}';

  Future<void> _sendCode() async {
    final s = S.of(context);
    if (_digits.length != 9) {
      showToast(context, s.invalidPhone, kind: ToastKind.error);
      return;
    }
    setState(() => _sending = true);
    final code = await context.read<PhoneApi>().sendCode(_fullPhone);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _sentTo = _fullPhone;
      _code.clear();
      _secondsLeft = _resendSeconds;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) t.cancel();
      setState(() => _secondsLeft--);
    });
    // Демо-режим: показуємо код, який у реальному застосунку прийшов би в SMS.
    showToast(context, s.demoCode(code));
    _codeFocus.requestFocus();
  }

  Future<void> _confirm() async {
    final s = S.of(context);
    final phoneApi = context.read<PhoneApi>();
    final profile = context.read<ProfileBloc>();
    setState(() => _verifying = true);
    try {
      await phoneApi.verify(_sentTo!, _code.text);
      profile.add(ProfilePhoneChanged(_sentTo!));
      if (!mounted) return;
      showToast(context, s.phoneUpdated, kind: ToastKind.success);
      Navigator.of(context).pop();
    } on ApiException {
      if (!mounted) return;
      _code.clear();
      showToast(context, s.wrongCode, kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: GoogleFonts.manrope().fontFamily),
      ),
      child: Builder(builder: _buildBody),
    );
  }

  Widget _buildBody(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    final current = context.select((ProfileBloc b) => b.state.user?.phone);
    final codeSent = _sentTo != null;
    final mm = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (_secondsLeft % 60).toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: [
          const DecorBox(right: -74, top: -42, width: 200, height: 150, angle: -20, opacity: 0.9),
          const DecorBox(left: -80, bottom: 10, width: 220, height: 160, angle: 20, opacity: 0.9),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ScreenHeader(
                    title: s.phoneNumber,
                    chevron: true,
                    titleStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: p.textStrong),
                  ),
                  const SizedBox(height: 36),
                  _Label(s.currentNumber),
                  _PhoneBox(
                    filled: true,
                    child: Text(
                      current ?? s.noPhone,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.muted),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _Label(s.newNumber),
                  _PhoneBox(
                    filled: false,
                    child: TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, _UaPhoneFormatter()],
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        prefixText: '+380 ',
                        prefixStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text),
                        hintText: '__ ___ __ __',
                        hintStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.hint),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  GradientButton(
                    label: s.sendCode,
                    height: 54,
                    radius: 16,
                    loading: _sending,
                    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.375),
                    gradient: const LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xFF30980E), Color(0xFF0B5607)],
                    ),
                    onPressed: (_secondsLeft > 0 && codeSent) ? null : _sendCode,
                  ),
                  const SizedBox(height: 24),
                  Divider(color: p.disabled, height: 1),
                  const SizedBox(height: 24),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: codeSent ? 1 : 0.4,
                    child: IgnorePointer(
                      ignoring: !codeSent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            s.stepTwo,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: p.textSecondary),
                          ),
                          const SizedBox(height: 20),
                          _CodeInput(controller: _code, focusNode: _codeFocus),
                          const SizedBox(height: 20),
                          if (codeSent) ...[
                            Text(
                              s.codeSentTo(_sentTo!),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: p.textSecondary),
                            ),
                            const SizedBox(height: 4),
                            Center(
                              child: GestureDetector(
                                onTap: _secondsLeft > 0 ? null : _sendCode,
                                child: Text(
                                  _secondsLeft > 0 ? s.resendIn('$mm:$ss') : s.resend,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: _secondsLeft > 0 ? p.hint : AppPalette.green,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                          GradientButton(
                            label: s.confirmPhone,
                            height: 54,
                            radius: 16,
                            loading: _verifying,
                            textStyle:
                                const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.375),
                            onPressed: _code.text.length == 4 ? _confirm : null,
                          ),
                          const SizedBox(height: 9),
                          Text(
                            s.confirmHint,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: p.hint),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.palette.text)),
      );
}

class _PhoneBox extends StatelessWidget {
  const _PhoneBox({required this.filled, required this.child});

  final bool filled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: filled ? p.filledField : p.surface,
        border: Border.all(color: filled ? p.border : AppPalette.green),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? p.iconBackground : p.greenIconBackground,
            ),
            child: Icon(Icons.phone_rounded, size: 15, color: filled ? p.muted : AppPalette.green),
          ),
          const SizedBox(width: 12),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// 4 клітинки коду. Під ними — прихований TextField, що приймає цифри.
class _CodeInput extends StatelessWidget {
  const _CodeInput({required this.controller, required this.focusNode});

  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final code = controller.text;
    return GestureDetector(
      onTap: focusNode.requestFocus,
      child: Stack(
        children: [
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: 64,
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                keyboardType: TextInputType.number,
                maxLength: 4,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                showCursor: false,
                decoration: const InputDecoration(counterText: '', border: InputBorder.none),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 4; i++) ...[
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i < code.length ? p.filledField : p.surface,
                    border: Border.all(color: i < code.length ? p.border : AppPalette.green),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    i < code.length ? code[i] : '',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: p.text),
                  ),
                ),
                if (i < 3) const SizedBox(width: 14),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Форматує 9 цифр як «67 123 45 67».
class _UaPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 9) digits = digits.substring(0, 9);
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 2 || i == 5 || i == 7) buf.write(' ');
      buf.write(digits[i]);
    }
    final text = buf.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
