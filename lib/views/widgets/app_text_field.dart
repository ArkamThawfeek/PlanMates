import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

/// Uppercase field label used above every input.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 8),
    child: Text(text.toUpperCase(), style: AppText.label),
  );
}

/// Labelled text input matching the design: dark field, Lucide prefix icon,
/// optional show/hide toggle for passwords, and inline validation messages.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.controller,
    this.validator,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.maxLines = 1,
    this.maxLength,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    this.onChanged,
    this.enabled = true,
    this.autofillHints,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final int maxLines;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final Iterable<String>? autofillHints;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscure;

  bool get _plain =>
      !widget.obscure &&
      widget.keyboardType != TextInputType.emailAddress &&
      widget.textCapitalization != TextCapitalization.characters;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(widget.label),
          TextFormField(
            controller: widget.controller,
            validator: widget.validator,
            obscureText: _hidden,
            enabled: widget.enabled,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            maxLines: widget.obscure ? 1 : widget.maxLines,
            maxLength: widget.maxLength,
            inputFormatters: widget.inputFormatters,
            textCapitalization: widget.textCapitalization,
            onFieldSubmitted: widget.onSubmitted,
            onChanged: widget.onChanged,
            autofillHints: widget.autofillHints,
            // No autocorrect / suggestions for emails, codes and passwords.
            autocorrect: _plain,
            enableSuggestions: _plain,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            style: const TextStyle(color: AppColors.text, fontSize: 13),
            decoration: InputDecoration(
              hintText: widget.hint,
              counterText: '',
              prefixIcon: Padding(
                padding: EdgeInsets.only(
                  left: 13,
                  right: 10,
                  bottom: widget.maxLines > 1
                      ? (widget.maxLines - 1) * 18.0
                      : 0,
                ),
                child: Icon(widget.icon, size: 16, color: AppColors.label),
              ),
              prefixIconConstraints: const BoxConstraints(minWidth: 39),
              suffixIcon: widget.obscure
                  ? IconButton(
                      tooltip: _hidden ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: Icon(
                        _hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                        size: 16,
                        color: AppColors.label,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// A read-only field that opens a picker (date, time) when tapped.
class AppPickerField extends StatelessWidget {
  const AppPickerField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onTap,
    this.value,
    this.hasError = false,
    this.enabled = true,
  });

  final String label;
  final String hint;
  final IconData icon;
  final VoidCallback onTap;
  final String? value;
  final bool hasError;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label),
          Opacity(
            opacity: enabled ? 1 : 0.55,
            child: Material(
              color: AppColors.field,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
                side: BorderSide(
                  color: hasError ? AppColors.danger : AppColors.borderStrong,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: enabled ? onTap : null,
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      const SizedBox(width: 13),
                      Icon(icon, size: 16, color: AppColors.label),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          value ?? hint,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: value == null
                                ? const Color(0xFF777777)
                                : AppColors.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
