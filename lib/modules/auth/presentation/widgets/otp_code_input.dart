import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/verify_email_code.dart';

class OtpCodeInput extends StatefulWidget {
  const OtpCodeInput({
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.errorText,
    this.length = verificationCodeLength,
    super.key,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final String? errorText;
  final int length;

  @override
  State<OtpCodeInput> createState() => _OtpCodeInputState();
}

class _OtpCodeInputState extends State<OtpCodeInput> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode = FocusNode()..addListener(handleFocusChange);
  }

  @override
  void didUpdateWidget(OtpCodeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
    final reenabled = !oldWidget.enabled && widget.enabled;
    final errorAppeared =
        oldWidget.errorText == null && widget.errorText != null;
    if (widget.enabled && (reenabled || errorAppeared)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) focusInput();
      });
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(handleFocusChange)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void handleFocusChange() {
    if (mounted) setState(() {});
  }

  void focusInput() {
    if (!widget.enabled) return;
    _focusNode.requestFocus();
    _controller.selection = TextSelection.collapsed(
      offset: _controller.text.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasError = widget.errorText != null;
    final activeIndex = widget.value.length < widget.length
        ? widget.value.length
        : widget.length - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: focusInput,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: 0,
                alwaysIncludeSemantics: true,
                child: SizedBox(
                  height: 56,
                  width: double.infinity,
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    autofocus: true,
                    decoration: InputDecoration(labelText: widget.label),
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(widget.length),
                    ],
                    onChanged: widget.onChanged,
                  ),
                ),
              ),
              ExcludeSemantics(
                child: IgnorePointer(
                  child: Row(
                    children: [
                      for (var index = 0; index < widget.length; index++) ...[
                        if (index > 0) const SizedBox(width: 8),
                        Expanded(
                          child: _OtpDigitBox(
                            digit: index < widget.value.length
                                ? widget.value[index]
                                : '',
                            isFocused:
                                widget.enabled &&
                                _focusNode.hasFocus &&
                                index == activeIndex,
                            hasError: hasError,
                            enabled: widget.enabled,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.errorText case final error?) ...[
          const SizedBox(height: 10),
          Text(
            error,
            textAlign: TextAlign.center,
            style: context.typography.cardSubtitle.copyWith(
              color: palette.danger,
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }
}

class _OtpDigitBox extends StatelessWidget {
  const _OtpDigitBox({
    required this.digit,
    required this.isFocused,
    required this.hasError,
    required this.enabled,
  });

  final String digit;
  final bool isFocused;
  final bool hasError;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final borderColor = hasError
        ? palette.danger
        : isFocused
        ? palette.action
        : enabled
        ? palette.inputBorder
        : palette.divider;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: borderColor,
          width: isFocused || hasError ? 1.5 : 1,
        ),
      ),
      child: digit.isNotEmpty
          ? Text(
              digit,
              style: context.typography.cardTitle.copyWith(
                fontSize: 22,
                color: enabled ? palette.textPrimary : palette.textMuted,
              ),
            )
          : isFocused
          ? Container(
              width: 2,
              height: 24,
              decoration: BoxDecoration(
                color: palette.action,
                borderRadius: BorderRadius.circular(1),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
