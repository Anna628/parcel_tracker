import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../widgets/common.dart';

/// Спільний каркас екранів входу/реєстрації: коробки по кутах
/// і прокручуваний контент по центру з відступами 48px.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.children,
    this.bottomBoxOffset = -34,
    this.topSpace = 90,
    this.bottomSpace = 120,
  });

  final List<Widget> children;
  final double bottomBoxOffset;

  /// Мінімальні відступи над і під вмістом (місце для декоративних коробок).
  final double topSpace;
  final double bottomSpace;

  @override
  Widget build(BuildContext context) {
    // Центруємо відносно всього екрана, а не видимої над клавіатурою частини:
    // інакше відкриття клавіатури перераховує центр і форма «стрибає».
    // viewPadding, на відміну від padding, не змінюється, коли з'являється клавіатура.
    final media = MediaQuery.of(context);
    final screenHeight = media.size.height - media.viewPadding.vertical;
    return Scaffold(
      backgroundColor: context.palette.background,
      body: Stack(
        children: [
          const DecorBox(left: -130, top: -147, angle: 92.54),
          DecorBox(right: -119, bottom: bottomBoxOffset),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: screenHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: topSpace),
                    ...children,
                    SizedBox(height: bottomSpace),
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

class AuthTitle extends StatelessWidget {
  const AuthTitle({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: p.text),
        ),
        const SizedBox(height: 16),
        Text(
          subtitle,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: p.text),
        ),
      ],
    );
  }
}

class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.label, required this.onPressed, this.loading = false});

  final String label;
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: loading ? null : onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 47,
          decoration: BoxDecoration(
            border: Border.all(color: p.text.withValues(alpha: 0.55)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: loading
              ? const Center(
                  child: SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppPalette.green),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/images/google.png', width: 22, height: 22),
                    const SizedBox(width: 12),
                    Text(label, style: TextStyle(fontSize: 13, letterSpacing: 0.13, color: p.text)),
                  ],
                ),
        ),
      ),
    );
  }
}

class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({super.key, required this.text, required this.link, required this.onTap});

  final String text;
  final String link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(text, style: TextStyle(fontSize: 12, color: p.text)),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              link,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text),
            ),
          ),
        ),
      ],
    );
  }
}

String? validateEmail(String? v, {required String requiredMsg, required String invalidMsg}) {
  if (v == null || v.trim().isEmpty) return requiredMsg;
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) return invalidMsg;
  return null;
}
