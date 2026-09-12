import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The product's text input.
///
/// Always renders its error slot as reserved space rather than inserting a row
/// when validation fails, so a form does not jump under the user's thumb at
/// the exact moment they are reading what went wrong.
class DcwTextField extends StatelessWidget {
  const DcwTextField({
    required this.label,
    this.controller,
    this.hint,
    this.errorText,
    this.helperText,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.prefix,
    this.suffix,
    this.obscureText = false,
    this.enabled = true,
    this.autofocus = false,
    this.maxLines = 1,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.autofillHints,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? errorText;
  final String? helperText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? prefix;
  final Widget? suffix;
  final bool obscureText;
  final bool enabled;
  final bool autofocus;
  final int maxLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasError = errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.labelSmall.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: DcwSpacing.xs),
        TextField(
          controller: controller,
          enabled: enabled,
          autofocus: autofocus,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          maxLength: maxLength,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          autofillHints: autofillHints,
          style: context.text.bodyLarge,
          cursorColor: colors.accent,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: context.text.bodyLarge.copyWith(
              color: colors.textDisabled,
            ),
            prefixIcon: prefix,
            suffixIcon: suffix,
            filled: true,
            fillColor: enabled ? colors.surfaceRaised : colors.surfaceSunken,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: DcwSpacing.lg,
              vertical: DcwSpacing.md,
            ),
            border: _border(colors.border),
            enabledBorder: _border(hasError ? colors.danger : colors.border),
            focusedBorder: _border(
              hasError ? colors.danger : colors.accent,
              width: 2,
            ),
            disabledBorder: _border(colors.border),
            errorBorder: _border(colors.danger),
          ),
        ),
        // Reserved, so the layout never shifts when an error appears.
        SizedBox(
          height: DcwSpacing.xl,
          child: (hasError || helperText != null)
              ? Padding(
                  padding: const EdgeInsets.only(top: DcwSpacing.xs),
                  child: Text(
                    errorText ?? helperText!,
                    style: context.text.labelSmall.copyWith(
                      color: hasError ? colors.danger : colors.textSecondary,
                    ),
                  ),
                )
              : null,
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: DcwRadius.allMd,
        borderSide: BorderSide(color: color, width: width),
      );
}
