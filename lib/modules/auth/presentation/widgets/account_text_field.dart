import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:vanep_mobile/core/ui/vanep_text_field.dart';

class AccountTextField extends StatefulWidget {
  const AccountTextField({
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.errorText,
    this.hintText,
    this.supportText,
    this.prefixIcon,
    this.enabled = true,
    this.obscureText = false,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.inputFormatters,
    super.key,
  });

  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final String? hintText;
  final String? supportText;
  final IconData? prefixIcon;
  final bool enabled;
  final bool obscureText;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<AccountTextField> createState() => _AccountTextFieldState();
}

class _AccountTextFieldState extends State<AccountTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VanepTextField(
      label: widget.label,
      controller: _controller,
      onChanged: widget.onChanged,
      errorText: widget.errorText,
      hintText: widget.hintText,
      supportText: widget.supportText,
      prefixIcon: widget.prefixIcon,
      enabled: widget.enabled,
      obscureText: widget.obscureText,
      autofocus: widget.autofocus,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      inputFormatters: widget.inputFormatters,
    );
  }
}
