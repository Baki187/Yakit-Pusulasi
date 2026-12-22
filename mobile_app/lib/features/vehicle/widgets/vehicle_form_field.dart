// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../l10n/app_localizations.dart';

enum VehicleFieldKind { text, integer, decimal, signedDecimal }

/// Araç formlarının ortak metin ve sayı alanı.
class VehicleFormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final VehicleFieldKind kind;
  final String? suffix;
  final String? helper;
  final int? maxLength;
  final int maxLines;
  final FormFieldValidator<String>? validator;

  /// Sunucudan gelen alan hatası; doğrulama mesajının önüne geçer.
  final String? serverError;
  final ValueChanged<String>? onChanged;

  const VehicleFormField({
    super.key,
    required this.controller,
    required this.label,
    this.kind = VehicleFieldKind.text,
    this.suffix,
    this.helper,
    this.maxLength,
    this.maxLines = 1,
    this.validator,
    this.serverError,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isText = kind == VehicleFieldKind.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        validator: validator,
        forceErrorText: serverError,
        onChanged: onChanged,
        maxLines: maxLines,
        textInputAction:
            maxLines == 1 ? TextInputAction.next : TextInputAction.newline,
        textCapitalization:
            isText ? TextCapitalization.sentences : TextCapitalization.none,
        keyboardType: switch (kind) {
          VehicleFieldKind.text =>
            maxLines == 1 ? TextInputType.text : TextInputType.multiline,
          VehicleFieldKind.integer => TextInputType.number,
          VehicleFieldKind.decimal =>
            const TextInputType.numberWithOptions(decimal: true),
          VehicleFieldKind.signedDecimal =>
            const TextInputType.numberWithOptions(decimal: true, signed: true),
        },
        inputFormatters: [
          if (kind == VehicleFieldKind.integer)
            FilteringTextInputFormatter.digitsOnly,
          if (kind == VehicleFieldKind.decimal)
            FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
          if (kind == VehicleFieldKind.signedDecimal)
            FilteringTextInputFormatter.allow(RegExp('[0-9.,-]')),
          LengthLimitingTextInputFormatter(maxLength ?? (isText ? 100 : 10)),
        ],
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          helperText: helper,
          helperMaxLines: 3,
          errorMaxLines: 3,
        ),
      ),
    );
  }
}

/// Formu doğrular; hata varsa ilk hatalı alanı görünür yapar.
bool validateForm(GlobalKey<FormState> key) {
  final invalid = key.currentState!.validateGranularly();
  if (invalid.isEmpty) return true;
  Scrollable.ensureVisible(
    invalid.first.context,
    alignment: 0.1,
    duration: const Duration(milliseconds: 200),
  );
  return false;
}

/// Sunucu [name] alanını hatalı bildirdiyse gösterilecek metin.
String? serverFieldError(
  AppLocalizations l10n,
  Set<String> invalidFields,
  String name,
) =>
    invalidFields.contains(name) ? l10n.errorInvalidRequest : null;
