import 'package:english_edu/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:test/test.dart';

void main() {
  test('should_parse_hex_when_format_valid', () {
    expect(AppColors.fromHex('#FFD700'), const Color(0xFFFFD700));
    expect(AppColors.fromHex('#0277BD'), const Color(0xFF0277BD));
    expect(AppColors.fromHex('#000000'), const Color(0xFF000000));
  });

  test('should_throw_when_format_invalid', () {
    expect(() => AppColors.fromHex('FFD700'), throwsFormatException);
    expect(() => AppColors.fromHex('#FFF'), throwsFormatException);
    expect(() => AppColors.fromHex('#GGGGGG'), throwsFormatException);
    expect(() => AppColors.fromHex(''), throwsFormatException);
  });

  test('should_keep_accents_when_constants_read', () {
    expect(AppColors.accentPurpleLight, const Color(0xFF6750A4));
    expect(AppColors.accentPurpleDark, const Color(0xFFD0BCFF));
  });
}
