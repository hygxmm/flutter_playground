import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flash_im_shared_ui/flash_im_shared_ui.dart';

void main() {
  test('buildFlashImDarkTheme 保持既有视觉基线', () {
    final theme = buildFlashImDarkTheme();

    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.primary, const Color(0xFFF6C15A));
    expect(theme.colorScheme.surface, const Color(0xFF08111F));
    expect(theme.scaffoldBackgroundColor, const Color(0xFF040912));
  });
}
