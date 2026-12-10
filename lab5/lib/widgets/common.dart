import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/parcel.dart';
import '../theme/app_palette.dart';

/// Декоративна зелена коробка з макета (виглядає з-за країв екрана).
class DecorBox extends StatelessWidget {
  const DecorBox({
    super.key,
    this.left,
    this.top,
    this.right,
    this.bottom,
    this.width = 334,
    this.height = 245,
    this.angle = 0,
    this.flipY = false,
    this.opacity = 1,
  });

  final double? left, top, right, bottom;
  final double width, height;

  /// Кут у градусах, як у Figma.
  final double angle;
  final bool flipY;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    // Коли відкривається клавіатура, область екрана стає нижчою, і коробка,
    // прив'язана до низу, підіймалася б разом із нею. Тому нижню коробку
    // ставимо від верху: висота всього екрана від клавіатури не змінюється,
    // отже коробка лишається на місці (а під клавіатурою її просто не видно).
    final screenHeight = MediaQuery.sizeOf(context).height;
    final pinnedTop = bottom == null || top != null ? top : screenHeight - bottom! - height;
    return Positioned(
      left: left,
      top: pinnedTop,
      right: right,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..rotateZ(angle * math.pi / 180)
              ..scaleByDouble(1.0, flipY ? -1.0 : 1.0, 1.0, 1.0),
            child: Image.asset(
              'assets/images/box.png',
              width: width,
              height: height,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }
}

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.gradient = AppPalette.primaryGradient,
    this.loading = false,
    this.radius = 13,
    this.height = 50,
    this.textStyle,
  });

  final String label;
  final VoidCallback? onPressed;
  final Gradient gradient;
  final bool loading;
  final double radius;
  final double height;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = onPressed != null && !loading;
    final disabledLook = onPressed == null;
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: height,
        decoration: BoxDecoration(
          gradient: disabledLook ? null : gradient,
          color: disabledLook ? p.disabled : null,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: enabled ? onPressed : null,
          child: Center(
            child: loading
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                  )
                : Text(
                    label,
                    style: (textStyle ??
                            const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.12,
                            ))
                        .copyWith(color: disabledLook ? p.hint : Colors.white),
                  ),
          ),
        ),
      ),
    );
  }
}

class OutlineActionButton extends StatelessWidget {
  const OutlineActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.fontSize = 14,
    this.radius = 13,
    this.height = 51,
    this.borderWidth = 1,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final Color? color;
  final double fontSize;
  final double radius;
  final double height;
  final double borderWidth;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.palette.text;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: loading ? null : onPressed,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            border: Border.all(color: c, width: borderWidth),
            borderRadius: BorderRadius.circular(radius),
          ),
          alignment: Alignment.center,
          child: loading
              ? SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: c),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      IconTheme(data: IconThemeData(color: c, size: 18), child: icon!),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      label,
                      style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: c),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Поле вводу з підписом над ним, як у макеті.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.child,
    this.labelStyle,
  });

  final String label;
  final Widget child;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: labelStyle ?? TextStyle(fontSize: 12, color: context.palette.text)),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.icon,
    this.hint,
    this.obscure = false,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.minHeight,
    this.inputFormatters,
    this.thinBorder = false,
    this.fontSize = 13,
    this.letterSpacing,
    this.onChanged,
    this.autofillHints,
  });

  final TextEditingController? controller;
  final Widget? icon;
  final String? hint;
  final bool obscure;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final double? minHeight;
  final List<TextInputFormatter>? inputFormatters;

  /// Тонка темна рамка 0.5px — для екранів входу/реєстрації.
  final bool thinBorder;
  final double fontSize;
  final double? letterSpacing;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );
    final baseColor = widget.thinBorder ? p.text.withValues(alpha: 0.55) : p.fieldBorder;
    // Лінія 0.5px розмивається нерівно, тому контур завжди 1px.
    const baseWidth = 1.0;
    final multiline = widget.maxLines > 1;
    // Розмір шрифту не залежить від «ока», інакше поле пароля міняє висоту.
    final fontSize = widget.obscure ? 16.0 : widget.fontSize;
    const messageStyle = TextStyle(fontSize: 10.5, height: 1.1);

    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      validator: widget.validator,
      // Помилка зникає, щойно поле заповнене правильно.
      autovalidateMode: AutovalidateMode.onUserInteraction,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      maxLines: widget.obscure ? 1 : widget.maxLines,
      minLines: multiline ? 3 : null,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      autofillHints: widget.autofillHints,
      // Поле з підписом помилки під ним цілком видно над клавіатурою.
      scrollPadding: const EdgeInsets.only(bottom: 80),
      style: TextStyle(
        fontSize: fontSize,
        height: 1.2,
        fontWeight: _hidden ? FontWeight.w600 : FontWeight.w400,
        letterSpacing: _hidden ? 1.6 : widget.letterSpacing,
        color: p.text,
      ),
      decoration: InputDecoration(
        isDense: true,
        // Порожній рядок під полем резервує місце для тексту помилки,
        // тож поява «Обов'язкове поле» не зсуває решту форми.
        helperText: widget.validator == null ? null : ' ',
        helperStyle: messageStyle,
        errorMaxLines: 1,
        hintText: widget.hint,
        hintStyle: TextStyle(fontSize: 13, color: p.hint),
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: widget.thinBorder ? 14 : 16),
        prefixIcon: widget.icon == null
            ? null
            : Padding(
                padding: EdgeInsets.only(left: 14, right: 14, bottom: multiline ? 44 : 0),
                child: IconTheme(data: IconThemeData(color: p.text, size: 18), child: widget.icon!),
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 20),
        // Кнопка «ока» не робить поле пароля вищим за звичайні поля.
        suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 36),
        suffixIcon: widget.obscure
            ? IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(
                  _hidden ? Icons.visibility : Icons.visibility_off,
                  size: 19,
                  color: p.text,
                ),
              )
            : null,
        enabledBorder: border(baseColor, baseWidth),
        border: border(baseColor, baseWidth),
        focusedBorder: border(AppPalette.green, 1.2),
        errorBorder: border(AppPalette.danger),
        focusedErrorBorder: border(AppPalette.danger, 1.2),
        errorStyle: messageStyle.copyWith(color: AppPalette.danger),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key, this.fontSize = 10, this.horizontal = 14});

  final String label;
  final double fontSize;
  final double horizontal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontal, vertical: 6),
      decoration: BoxDecoration(
        gradient: AppPalette.primaryGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: fontSize, color: Colors.white, letterSpacing: 0.7),
      ),
    );
  }
}

class CircleBackButton extends StatelessWidget {
  const CircleBackButton({super.key, this.size = 44, this.chevron = false});

  final double size;

  /// На екрані телефону — шеврон «<» замість стрілки.
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      shape: CircleBorder(
        side: BorderSide(color: chevron ? p.hint : p.text.withValues(alpha: 0.2)),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => Navigator.of(context).maybePop(),
        child: SizedBox.square(
          dimension: size,
          child: Icon(
            chevron ? Icons.chevron_left_rounded : Icons.arrow_back_rounded,
            size: chevron ? 26 : 20,
            color: p.text,
          ),
        ),
      ),
    );
  }
}

/// Шапка з круглою кнопкою «назад» і заголовком по центру.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.titleStyle, this.chevron = false, this.trailing});

  final String title;
  final TextStyle? titleStyle;
  final bool chevron;

  /// Кнопка праворуч (наприклад, «Редагувати»).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(alignment: Alignment.centerLeft, child: CircleBackButton(chevron: chevron, size: chevron ? 40 : 44)),
          if (trailing != null) Align(alignment: Alignment.centerRight, child: trailing),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 52),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: titleStyle ??
                  TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: context.palette.text),
            ),
          ),
        ],
      ),
    );
  }
}

class CarrierLogo extends StatelessWidget {
  const CarrierLogo(this.carrier, {super.key, this.size = 38});

  final Carrier carrier;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = carrier.logoAsset;
    if (asset == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: context.palette.greenIconBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(Icons.local_shipping_rounded, color: AppPalette.green, size: size * 0.55),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final line = Expanded(child: Divider(color: p.border, thickness: 0.5));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          line,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: p.text)),
          ),
          line,
        ],
      ),
    );
  }
}

/// Маленький квадратний чекбокс 11×11 з макета.
class RememberMe extends StatelessWidget {
  const RememberMe({super.key, required this.value, required this.onChanged, required this.label});

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: value ? AppPalette.green : null,
                border: Border.all(color: value ? AppPalette.green : p.text.withValues(alpha: 0.55)),
                borderRadius: BorderRadius.circular(2),
              ),
              child: value ? const Icon(Icons.check, size: 10, color: Colors.white) : null,
            ),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontSize: 12, letterSpacing: 0.36, color: p.text)),
          ],
        ),
      ),
    );
  }
}

enum ToastKind { success, info, error }

/// Спливаюче повідомлення в стилі застосунку: біла картка з кольоровою іконкою.
void showToast(BuildContext context, String message, {ToastKind kind = ToastKind.info}) {
  final p = context.palette;
  final (IconData icon, Color color) = switch (kind) {
    ToastKind.success => (Icons.check_rounded, AppPalette.green),
    ToastKind.error => (Icons.priority_high_rounded, AppPalette.danger),
    ToastKind.info => (Icons.info_outline_rounded, AppPalette.green),
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        duration: const Duration(seconds: 3),
        content: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 18, offset: const Offset(0, 6)),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 1.3, color: p.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
}

/// Фото посилки: асет-заглушка, локальний файл або посилання з мережі.
class ParcelPhoto extends StatelessWidget {
  const ParcelPhoto(this.path, {super.key, this.fit = BoxFit.cover});

  final String path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    Widget fallback(BuildContext _, Object _, StackTrace? _) =>
        Icon(Icons.broken_image_outlined, size: 40, color: context.palette.hint);
    if (path.startsWith('http')) {
      return Image.network(path, fit: fit, errorBuilder: fallback);
    }
    return Image.asset(path, fit: fit, errorBuilder: fallback);
  }
}
