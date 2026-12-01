import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/main.dart';

/// Exact implementation of the official W3C WCAG 2.1 relative luminance
/// and contrast ratio algorithm.
/// Reference: https://www.w3.org/TR/WCAG21/#dfn-relative-luminance
double wcagLinearize(double component) {
  if (component <= 0.04045) {
    return component / 12.92;
  }
  return math.pow((component + 0.055) / 1.055, 2.4) as double;
}

double wcagRelativeLuminance(Color color) {
  final r = wcagLinearize(color.r);
  final g = wcagLinearize(color.g);
  final b = wcagLinearize(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double wcagContrastRatio(Color c1, Color c2) {
  final l1 = wcagRelativeLuminance(c1);
  final l2 = wcagRelativeLuminance(c2);
  final higher = math.max(l1, l2);
  final lower = math.min(l1, l2);
  return (higher + 0.05) / (lower + 0.05);
}

void main() {
  group('WCAG 2.1 Contrast Verification (Production Theme & UI Tokens)', () {
    // Production theme references
    final scaffoldBg = appTheme.scaffoldBackgroundColor; // #F2E7CF
    final textPrimary = appTheme.colorScheme.onSurface; // #2E2012
    final primaryGold = appTheme.colorScheme.primary; // #B08A3E
    const cardSurface = Color(0xFFFBF8F0); // Production Card surface
    const buttonTextDark = Color(
      0xFF241708,
    ); // Production button foreground on gold

    test('1. Pair A: Primary text (#2E2012) on Parchment scaffold (#F2E7CF) meets WCAG AAA', () {
      final ratio = wcagContrastRatio(textPrimary, scaffoldBg);
      // Exact calculation: (0.805341 + 0.05) / (0.016575 + 0.05) = 12.85:1
      expect(ratio, closeTo(12.85, 0.05));
      expect(
        ratio,
        greaterThanOrEqualTo(7.0),
        reason: 'Must exceed WCAG AAA (7.0:1)',
      );
    });

    test('2. Pair B: Primary text (#2E2012) on Card surface (#FBF8F0) meets WCAG AAA', () {
      final ratio = wcagContrastRatio(textPrimary, cardSurface);
      // Exact calculation: (0.939353 + 0.05) / (0.016575 + 0.05) = 14.86:1
      expect(ratio, closeTo(14.86, 0.05));
      expect(
        ratio,
        greaterThanOrEqualTo(7.0),
        reason: 'Must exceed WCAG AAA (7.0:1)',
      );
    });

    test('3. Pair C (Action Buttons): Button text (#241708) on Gold button (#B08A3E) meets WCAG AA', () {
      final ratio = wcagContrastRatio(buttonTextDark, primaryGold);
      // Exact calculation: (0.277549 + 0.05) / (0.010054 + 0.05) = 5.45:1
      expect(ratio, closeTo(5.45, 0.05));
      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: 'Must meet WCAG AA normal text (4.5:1)',
      );
    });

    test('4. Deep Umber text (#2E2012) on Gold (#B08A3E) meets WCAG AA', () {
      final ratio = wcagContrastRatio(textPrimary, primaryGold);
      // Exact calculation: (0.277549 + 0.05) / (0.016575 + 0.05) = 4.92:1
      expect(ratio, closeTo(4.92, 0.05));
      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: 'Must meet WCAG AA normal text (4.5:1)',
      );
    });

    test(
      '5. Mathematical verification of Gold (#B08A3E) on Parchment (#F2E7CF)',
      () {
        final ratio = wcagContrastRatio(primaryGold, scaffoldBg);
        // Exact calculation: (0.805341 + 0.05) / (0.277549 + 0.05) = 2.61:1
        expect(ratio, closeTo(2.61, 0.05));
        // Documents that #B08A3E on #F2E7CF is 2.61:1, verifying that the previous
        // report attribution of 4.92:1 was conflated with textPrimary on primaryGold.
        // In production, #B08A3E on #F2E7CF is used solely for non-text borders/decorations
        // and button surfaces hosting high-contrast dark text, NOT as normal body text.
      },
    );

    test('6. Consistency between custom WCAG implementation and Flutter computeLuminance', () {
      final flutterLumGold = primaryGold.computeLuminance();
      final customLumGold = wcagRelativeLuminance(primaryGold);
      expect(flutterLumGold, closeTo(customLumGold, 0.0001));

      final flutterLumScaffold = scaffoldBg.computeLuminance();
      final customLumScaffold = wcagRelativeLuminance(scaffoldBg);
      expect(flutterLumScaffold, closeTo(customLumScaffold, 0.0001));

      final flutterLumText = textPrimary.computeLuminance();
      final customLumText = wcagRelativeLuminance(textPrimary);
      expect(flutterLumText, closeTo(customLumText, 0.0001));
    });
  });
}
