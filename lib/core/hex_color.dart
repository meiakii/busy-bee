import 'package:flutter/material.dart';

Color parseHex(String hex) {
  final clean = hex.replaceAll('#', '');
  final value = int.tryParse(clean, radix: 16) ?? 0xA8D5E5;
  return Color(0xFF000000 | value);
}
