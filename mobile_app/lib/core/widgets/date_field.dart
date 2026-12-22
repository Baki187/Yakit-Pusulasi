// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Dokununca tarih seçici açan, yazılamayan alan.
class DateField extends StatelessWidget {
  final String label;
  final String text;
  final String? error;
  final VoidCallback onTap;

  const DateField({
    super.key,
    required this.label,
    required this.text,
    this.error,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              errorText: error,
              suffixIcon: const Icon(Icons.calendar_today_outlined),
            ),
            child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ),
      );
}
