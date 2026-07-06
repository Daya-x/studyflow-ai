import 'package:flutter/material.dart';

/// A password field with an accessible visibility control.
class PasswordField extends StatefulWidget {
  /// Creates a controlled password field.
  const PasswordField({
    required this.controller,
    required this.validator,
    required this.textInputAction,
    this.onSubmitted,
    super.key,
  });

  /// Owns the current password text.
  final TextEditingController controller;

  /// Validates the entered password.
  final FormFieldValidator<String> validator;

  /// Keyboard action displayed for this field.
  final TextInputAction textInputAction;

  /// Called when the keyboard submits the field.
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: const Key('passwordField'),
      controller: widget.controller,
      validator: widget.validator,
      obscureText: _obscured,
      autofillHints: const [AutofillHints.password],
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: 'Password',
        hintText: 'At least 8 characters',
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: _obscured ? 'Show password' : 'Hide password',
          onPressed: () => setState(() => _obscured = !_obscured),
          icon: Icon(
            _obscured
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
          ),
        ),
      ),
    );
  }
}
