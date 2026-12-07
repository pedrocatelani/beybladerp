import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

class LrbTextField extends StatefulWidget {
  const LrbTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.password = false,
    this.readOnly = false,
    this.onTap,
    this.maxLength,
    this.inputFormatters,
    this.onChanged,
    this.suffixIcon,
    this.autofocus = false,
    this.autofillHints,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final bool password;
  final bool readOnly;
  final VoidCallback? onTap;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final IconData? suffixIcon;
  final bool autofocus;
  final Iterable<String>? autofillHints;

  @override
  State<LrbTextField> createState() => _LrbTextFieldState();
}

class _LrbTextFieldState extends State<LrbTextField> {
  bool _hidden = true;

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    final Widget? suffix =
        widget.password
            ? IconButton(
              tooltip: _hidden ? 'Mostrar senha' : 'Ocultar senha',
              icon: Icon(
                _hidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
                color: LrbColors.muted,
              ),
              onPressed: () => setState(() => _hidden = !_hidden),
            )
            : widget.suffixIcon != null
            ? Icon(widget.suffixIcon, size: 20, color: LrbColors.muted)
            : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label.toUpperCase(), style: LrbText.label()),
        const SizedBox(height: 6),
        TextFormField(
          controller: widget.controller,
          obscureText: widget.password && _hidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          validator: widget.validator,
          readOnly: widget.readOnly,
          onTap: widget.onTap,
          maxLength: widget.maxLength,
          inputFormatters: widget.inputFormatters,
          onChanged: widget.onChanged,
          autofocus: widget.autofocus,
          autofillHints: widget.autofillHints,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          style: LrbText.body(15),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: LrbText.body(15, color: const Color(0xFF7A8584)),
            helperText: widget.helper,
            helperMaxLines: 2,
            helperStyle: LrbText.body(12, color: LrbColors.muted),
            errorStyle: LrbText.body(12, color: LrbColors.error),
            errorMaxLines: 2,
            counterText: '',
            filled: true,
            fillColor: LrbColors.white,
            suffixIcon: suffix,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 15,
            ),
            enabledBorder: _border(LrbColors.border),
            focusedBorder: _border(LrbColors.petrol),
            errorBorder: _border(LrbColors.error),
            focusedErrorBorder: _border(LrbColors.error),
          ),
        ),
      ],
    );
  }
}
