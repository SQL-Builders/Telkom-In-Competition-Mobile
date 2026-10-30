import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

class TextFieldCustom extends StatelessWidget {
  const TextFieldCustom({
    super.key,
    required this.prefixIcon,
    required this.hintText,
    this.sufixIcon,
    this.showSufixIcon = true,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
  });

  final IconData prefixIcon;
  final IconData? sufixIcon;
  final String hintText;
  final bool showSufixIcon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF999999)),
        prefixIcon: Icon(prefixIcon, size: 20),
        suffixIcon: showSufixIcon && sufixIcon != null
            ? Icon(sufixIcon, color: AppColors.primary)
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFEAEAEA)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFEAEAEA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.muted),
        ),
      ),
    );
  }
}
