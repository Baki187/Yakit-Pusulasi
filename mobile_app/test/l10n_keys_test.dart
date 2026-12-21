import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

Set<String> _keys(String locale) {
  final file = File('lib/l10n/app_$locale.arb');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return json.keys.where((key) => !key.startsWith('@')).toSet();
}

void main() {
  test('TR ve EN anahtar kümeleri eşittir', () {
    final tr = _keys('tr');
    expect(tr, isNotEmpty);
    expect(_keys('en'), tr);
  });
}
