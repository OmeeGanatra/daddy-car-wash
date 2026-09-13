import 'package:dcw_ui/src/l10n/dcw_strings.dart';
import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_motion.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Six boxes for a verification code.
///
/// Built on a single hidden [TextField] rather than six separate ones. Six
/// fields means six focus nodes, and every implementation of that pattern ends
/// up mishandling paste, backspace across a boundary, or the Android SMS
/// autofill that delivers the whole code at once. One field with a painted
/// representation has none of those problems.
class DcwOtpField extends StatefulWidget {
  const DcwOtpField({
    required this.onCompleted,
    this.length = 6,
    this.controller,
    this.errorText,
    this.enabled = true,
    this.autofocus = true,
    this.onChanged,
    super.key,
  });

  /// Fired when the last digit is entered, so the caller need not watch length.
  final ValueChanged<String> onCompleted;

  final int length;
  final TextEditingController? controller;
  final String? errorText;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  State<DcwOtpField> createState() => _DcwOtpFieldState();
}

class _DcwOtpFieldState extends State<DcwOtpField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    if (widget.controller == null) _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {});
    widget.onChanged?.call(_controller.text);
    if (_controller.text.length == widget.length) {
      widget.onCompleted(_controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final digits = _controller.text;
    final hasError = widget.errorText != null;

    return Semantics(
      label: DcwStrings.of(context).otpFieldLabel(widget.length),
      textField: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              // The real input, invisible but focusable and autofillable.
              SizedBox(
                height: DcwSize.buttonLg,
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  autofocus: widget.autofocus,
                  keyboardType: TextInputType.number,
                  maxLength: widget.length,
                  // Lets Android's SMS Retriever fill the whole code at once.
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  showCursor: false,
                  style: const TextStyle(color: Colors.transparent),
                  decoration: const InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                  ),
                ),
              ),
              // The painted representation.
              IgnorePointer(
                child: Row(
                  children: [
                    for (var i = 0; i < widget.length; i++) ...[
                      Expanded(
                        child: _Box(
                          digit: i < digits.length ? digits[i] : null,
                          isActive: i == digits.length && _focusNode.hasFocus,
                          hasError: hasError,
                        ),
                      ),
                      if (i != widget.length - 1)
                        const SizedBox(width: DcwSpacing.sm),
                    ],
                  ],
                ),
              ),
            ],
          ),
          SizedBox(
            height: DcwSpacing.xl,
            child: hasError
                ? Padding(
                    padding: const EdgeInsets.only(top: DcwSpacing.xs),
                    child: Text(
                      widget.errorText!,
                      style: context.text.labelSmall.copyWith(
                        color: colors.danger,
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.digit,
    required this.isActive,
    required this.hasError,
  });

  final String? digit;
  final bool isActive;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final borderColor = hasError
        ? colors.danger
        : isActive
        ? colors.accent
        : colors.border;

    return AnimatedContainer(
      duration: DcwMotion.respecting(context, DcwMotion.instant),
      height: DcwSize.buttonLg,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: DcwRadius.allMd,
        border: Border.all(
          color: borderColor,
          width: isActive || hasError ? 2 : 1,
        ),
      ),
      child: Text(
        digit ?? '',
        style: context.text.headingMedium,
      ),
    );
  }
}
