import 'dart:io';
import 'dart:math';

import 'package:csslib/parser.dart' as css_parser;
import 'package:csslib/visitor.dart' as css;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:flutter_widget_from_html_core/src/internal/core_parser.dart';
import 'package:golden_toolkit/golden_toolkit.dart';

import '_constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Test helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Parses [gradientCss] as a `background-image` value and returns the first
/// CSS expression, which for a gradient will be a [css.FunctionTerm].
css.Expression? _expr(String gradientCss) {
  final sheet = css_parser.parse('a{background-image:$gradientCss}');
  final decls = sheet.collectDeclarations();
  if (decls.isEmpty) {
    return null;
  }
  final values = decls.first.values;
  if (values.isEmpty) {
    return null;
  }
  return values.first;
}

/// Parses and asserts a gradient, then casts it to [T].
T _parseAs<T extends CssGradient>(String gradientCss) {
  final result = tryParseGradient(_expr(gradientCss));
  expect(result, isNotNull, reason: 'Expected "$gradientCss" to parse');
  expect(result, isA<T>(), reason: 'Expected result to be $T');
  return result! as T;
}

void main() async {
  await loadAppFonts();
  // ───────────────────────────────────────────────────────────────────────────
  // tryParseGradient — null / unrecognised inputs
  // ───────────────────────────────────────────────────────────────────────────

  group('tryParseGradient: edge cases', () {
    test('returns null for null input', () {
      expect(tryParseGradient(null), isNull);
    });

    test('returns null for non-function expression', () {
      final sheet = css_parser.parse('a{color:#f00}');
      final decl = sheet.collectDeclarations().first;
      expect(tryParseGradient(decl.values.first), isNull);
    });

    test('returns null for unrecognised function', () {
      expect(tryParseGradient(_expr('drop-shadow(#f00, #00f)')), isNull);
    });

    test('returns null with fewer than 2 color stops', () {
      expect(tryParseGradient(_expr('linear-gradient(red)')), isNull);
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // linear-gradient: direction
  // ───────────────────────────────────────────────────────────────────────────

  group('CssLinearGradient: direction', () {
    test('default direction (no hint) is top→bottom (CSS 180deg)', () {
      final g = _parseAs<CssLinearGradient>('linear-gradient(red, blue)');
      expect(g.begin, equals(Alignment.topCenter));
      expect(g.end, equals(Alignment.bottomCenter));
    });

    test('to top  → bottom→top', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(to top, red, blue)');
      expect(g.begin, equals(Alignment.bottomCenter));
      expect(g.end, equals(Alignment.topCenter));
    });

    test('to bottom  → top→bottom', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(to bottom, red, blue)');
      expect(g.begin, equals(Alignment.topCenter));
      expect(g.end, equals(Alignment.bottomCenter));
    });

    test('to left  → right→left', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(to left, red, blue)');
      expect(g.begin, equals(Alignment.centerRight));
      expect(g.end, equals(Alignment.centerLeft));
    });

    test('to right  → left→right', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(to right, red, blue)');
      expect(g.begin, equals(Alignment.centerLeft));
      expect(g.end, equals(Alignment.centerRight));
    });

    test('to top right  → bottomLeft→topRight', () {
      final g = _parseAs<CssLinearGradient>(
          'linear-gradient(to top right, red, blue)');
      expect(g.begin, equals(Alignment.bottomLeft));
      expect(g.end, equals(Alignment.topRight));
    });

    test('to bottom left  → topRight→bottomLeft', () {
      final g = _parseAs<CssLinearGradient>(
          'linear-gradient(to bottom left, red, blue)');
      expect(g.begin, equals(Alignment.topRight));
      expect(g.end, equals(Alignment.bottomLeft));
    });

    test('corner keywords are order-insensitive (right top == top right)', () {
      final a = _parseAs<CssLinearGradient>(
          'linear-gradient(to top right, red, blue)');
      final b = _parseAs<CssLinearGradient>(
          'linear-gradient(to right top, red, blue)');
      expect(a.begin, equals(b.begin));
      expect(a.end, equals(b.end));
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // linear-gradient: angle-to-alignment math
  // ───────────────────────────────────────────────────────────────────────────

  group('CssLinearGradient: angle directions', () {
    test('0deg  → bottomCenter→topCenter (upward)', () {
      final g = _parseAs<CssLinearGradient>('linear-gradient(0deg, red, blue)');
      _expectAlignmentApprox(g.begin, Alignment.bottomCenter);
      _expectAlignmentApprox(g.end, Alignment.topCenter);
    });

    test('90deg  → centerLeft→centerRight (rightward)', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(90deg, red, blue)');
      _expectAlignmentApprox(g.begin, Alignment.centerLeft);
      _expectAlignmentApprox(g.end, Alignment.centerRight);
    });

    test('180deg  → topCenter→bottomCenter (downward)', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(180deg, red, blue)');
      _expectAlignmentApprox(g.begin, Alignment.topCenter);
      _expectAlignmentApprox(g.end, Alignment.bottomCenter);
    });

    test('270deg  → centerRight→centerLeft (leftward)', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(270deg, red, blue)');
      _expectAlignmentApprox(g.begin, Alignment.centerRight);
      _expectAlignmentApprox(g.end, Alignment.centerLeft);
    });

    test('45deg  → bottomLeft quadrant → topRight quadrant', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(45deg, red, blue)');
      // begin should be in bottom-left (-x, +y) quadrant
      expect(g.begin.x, lessThan(0));
      expect(g.begin.y, greaterThan(0));
      // end should be in top-right (+x, -y) quadrant
      expect(g.end.x, greaterThan(0));
      expect(g.end.y, lessThan(0));
    });

    test('0.5turn == 180deg (downward)', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(0.5turn, red, blue)');
      _expectAlignmentApprox(g.begin, Alignment.topCenter);
      _expectAlignmentApprox(g.end, Alignment.bottomCenter);
    });

    test('200grad == 180deg (downward)', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(200grad, red, blue)');
      _expectAlignmentApprox(g.begin, Alignment.topCenter);
      _expectAlignmentApprox(g.end, Alignment.bottomCenter);
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // linear-gradient: color stops
  // ───────────────────────────────────────────────────────────────────────────

  group('CssLinearGradient: color stops', () {
    test('two named stops, no positions', () {
      final g = _parseAs<CssLinearGradient>('linear-gradient(red, blue)');
      expect(g.stops.length, 2);
      expect(g.stops[0].color, equals(const Color(0xFFFF0000)));
      expect(g.stops[0].position, isNull);
      expect(g.stops[1].color, equals(const Color(0xFF0000FF)));
      expect(g.stops[1].position, isNull);
    });

    test('hex stops with explicit percentage positions', () {
      final g = _parseAs<CssLinearGradient>(
          'linear-gradient(#ff0000 0%, #0000ff 100%)');
      expect(g.stops[0].color, equals(const Color(0xFFFF0000)));
      expect(g.stops[0].position, closeTo(0.0, 1e-6));
      expect(g.stops[1].color, equals(const Color(0xFF0000FF)));
      expect(g.stops[1].position, closeTo(1.0, 1e-6));
    });

    test('three stops with mid-point position', () {
      final g = _parseAs<CssLinearGradient>(
          'linear-gradient(to right, red 0%, green 50%, blue 100%)');
      expect(g.stops.length, 3);
      expect(g.stops[1].color, equals(const Color(0xFF008000)));
      expect(g.stops[1].position, closeTo(0.5, 1e-6));
    });

    test('rgb() function stop is parsed correctly', () {
      final g = _parseAs<CssLinearGradient>(
          'linear-gradient(rgb(255, 0, 0), rgb(0, 0, 255))');
      expect(g.stops[0].color, equals(const Color(0xFFFF0000)));
      expect(g.stops[1].color, equals(const Color(0xFF0000FF)));
    });

    test('hsl() function stop is parsed correctly', () {
      final g = _parseAs<CssLinearGradient>(
          'linear-gradient(hsl(0, 100%, 50%), hsl(240, 100%, 50%))');
      expect(g.stops[0].color, equals(const Color(0xFFFF0000)));
      expect(g.stops[1].color, equals(const Color(0xFF0000FF)));
    });

    test('transparent stop has rawValue = Color(0x00000000)', () {
      final g =
          _parseAs<CssLinearGradient>('linear-gradient(transparent, red)');
      expect(g.stops.length, 2);
      expect(g.stops[0].color, equals(const Color(0x00000000)));
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // repeating-linear-gradient
  // ───────────────────────────────────────────────────────────────────────────

  group('CssLinearGradient: repeating flag', () {
    test('linear-gradient sets repeating=false', () {
      final g = _parseAs<CssLinearGradient>('linear-gradient(red, blue)');
      expect(g.repeating, isFalse);
    });

    test('repeating-linear-gradient sets repeating=true', () {
      final g = _parseAs<CssLinearGradient>(
          'repeating-linear-gradient(to right, red 0%, blue 20%)');
      expect(g.repeating, isTrue);
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // radial-gradient
  // ───────────────────────────────────────────────────────────────────────────

  group('CssRadialGradient: basics', () {
    test('two stops, no hint → defaults', () {
      final g = _parseAs<CssRadialGradient>('radial-gradient(red, blue)');
      expect(g.center, equals(Alignment.center));
      expect(g.isCircle, isFalse);
      expect(g.stops.length, 2);
      expect(g.repeating, isFalse);
    });

    test('circle keyword sets isCircle=true', () {
      final g =
          _parseAs<CssRadialGradient>('radial-gradient(circle, red, blue)');
      expect(g.isCircle, isTrue);
    });

    test('ellipse keyword sets isCircle=false', () {
      final g =
          _parseAs<CssRadialGradient>('radial-gradient(ellipse, red, blue)');
      expect(g.isCircle, isFalse);
    });

    test('circle at top right → center=topRight', () {
      final g = _parseAs<CssRadialGradient>(
          'radial-gradient(circle at top right, red, blue)');
      expect(g.isCircle, isTrue);
      expect(g.center, equals(Alignment.topRight));
    });

    test('at center → center=Alignment.center', () {
      final g =
          _parseAs<CssRadialGradient>('radial-gradient(at center, red, blue)');
      expect(g.center, equals(Alignment.center));
    });

    test('at bottom left → center=bottomLeft', () {
      final g = _parseAs<CssRadialGradient>(
          'radial-gradient(at bottom left, red, blue)');
      expect(g.center, equals(Alignment.bottomLeft));
    });

    test('repeating-radial-gradient sets repeating=true', () {
      final g = _parseAs<CssRadialGradient>(
          'repeating-radial-gradient(circle, red 0%, blue 20%)');
      expect(g.repeating, isTrue);
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // conic-gradient
  // ───────────────────────────────────────────────────────────────────────────

  group('CssConicGradient: basics', () {
    test('two stops, no hint → defaults', () {
      final g = _parseAs<CssConicGradient>('conic-gradient(red, blue)');
      expect(g.center, equals(Alignment.center));
      expect(g.startAngle, closeTo(0.0, 1e-6));
      expect(g.stops.length, 2);
      expect(g.repeating, isFalse);
    });

    test('from 90deg → startAngle = π/2', () {
      final g =
          _parseAs<CssConicGradient>('conic-gradient(from 90deg, red, blue)');
      expect(g.startAngle, closeTo(pi / 2, 1e-6));
    });

    test('from 180deg → startAngle = π', () {
      final g =
          _parseAs<CssConicGradient>('conic-gradient(from 180deg, red, blue)');
      expect(g.startAngle, closeTo(pi, 1e-6));
    });

    test('from 0.25turn → startAngle = π/2', () {
      final g = _parseAs<CssConicGradient>(
          'conic-gradient(from 0.25turn, red, blue)');
      expect(g.startAngle, closeTo(pi / 2, 1e-6));
    });

    test('at center → center=Alignment.center', () {
      final g = _parseAs<CssConicGradient>(
          'conic-gradient(from 90deg at center, red, blue)');
      expect(g.center, equals(Alignment.center));
      expect(g.startAngle, closeTo(pi / 2, 1e-6));
    });

    test('at top left → center=topLeft', () {
      final g =
          _parseAs<CssConicGradient>('conic-gradient(at top left, red, blue)');
      expect(g.center, equals(Alignment.topLeft));
    });

    test('repeating-conic-gradient sets repeating=true', () {
      final g = _parseAs<CssConicGradient>(
          'repeating-conic-gradient(from 0deg, red 0%, blue 25%)');
      expect(g.repeating, isTrue);
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // conic-gradient: angle-position stops
  // ───────────────────────────────────────────────────────────────────────────

  group('CssConicGradient: angle stop positions', () {
    test('0deg stop position → 0.0', () {
      final g =
          _parseAs<CssConicGradient>('conic-gradient(red 0deg, blue 360deg)');
      expect(g.stops[0].position, closeTo(0.0, 1e-6));
    });

    test('360deg stop position → 1.0 (not 0.0 via modulo)', () {
      final g =
          _parseAs<CssConicGradient>('conic-gradient(red 0deg, blue 360deg)');
      expect(g.stops[1].position, closeTo(1.0, 1e-6));
    });

    test('180deg stop position → 0.5', () {
      final g = _parseAs<CssConicGradient>(
          'conic-gradient(red 0deg, green 180deg, blue 360deg)');
      expect(g.stops[1].position, closeTo(0.5, 1e-6));
    });
  });

  final goldenSkipEnvVar = Platform.environment['GOLDEN_SKIP'];
  final goldenSkip = goldenSkipEnvVar == null
      ? Platform.isLinux
          ? null
          : 'Linux only'
      : 'GOLDEN_SKIP=$goldenSkipEnvVar';

  GoldenToolkit.runWithConfiguration(
    () {
      group(
        'gradient',
        () {
          const testCases = <String, String>{
            // linear-gradient
            'linear/to_bottom': 'linear-gradient(to bottom, #e74c3c, #3498db)',
            'linear/to_right': 'linear-gradient(to right, #e74c3c, #3498db)',
            'linear/45deg': 'linear-gradient(45deg, #e74c3c, #f39c12, #3498db)',
            'linear/to_bottom_right':
                'linear-gradient(to bottom right, #e74c3c, #3498db)',
            'linear/explicit_stops':
                'linear-gradient(to right, #e74c3c 0%, #f39c12 50%, #3498db 100%)',
            'linear/transparent':
                'linear-gradient(to right, transparent, #3498db)',
            'repeating-linear':
                'repeating-linear-gradient(to right, #e74c3c 0%, #3498db 20%)',

            // radial-gradient
            'radial/default_ellipse': 'radial-gradient(#e74c3c, #3498db)',
            'radial/circle': 'radial-gradient(circle, #e74c3c, #3498db)',
            'radial/circle_at_top_right':
                'radial-gradient(circle at top right, #e74c3c, #3498db)',
            'radial/at_bottom_left':
                'radial-gradient(at bottom left, #e74c3c, #3498db)',
            'repeating-radial':
                'repeating-radial-gradient(circle, #e74c3c 0%, #3498db 20%)',

            // conic-gradient
            'conic/default':
                'conic-gradient(#e74c3c, #f39c12, #2ecc71, #3498db)',
            'conic/from_45deg': 'conic-gradient(from 45deg, #e74c3c, #3498db)',
            'conic/at_top_left':
                'conic-gradient(at top left, #e74c3c, #3498db)',
            'conic/explicit_stops':
                'conic-gradient(#e74c3c 0deg, #f39c12 90deg, #2ecc71 180deg, #3498db 360deg)',
            'repeating-conic':
                'repeating-conic-gradient(from 0deg, #e74c3c 0%, #3498db 25%)',
          };

          for (final testCase in testCases.entries) {
            testGoldens(
              testCase.key,
              (tester) async {
                await tester.pumpWidgetBuilder(
                  HtmlWidget(
                    '<div style="background-image: ${testCase.value}; '
                    'width: 200px; height: 100px"></div>',
                  ),
                  wrapper: materialAppWrapper(theme: ThemeData.light()),
                  surfaceSize: const Size(200, 100),
                );
                await screenMatchesGolden(tester, testCase.key);
              },
              skip: goldenSkip != null,
            );
          }
        },
        skip: goldenSkip,
      );
    },
    config: GoldenToolkitConfiguration(
      fileNameFactory: (name) =>
          '$kGoldenFilePrefix/background/gradient/$name.png',
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

const _eps = 1e-4;

/// Asserts that [a] and [b] are within [_eps] of each other in both axes.
void _expectAlignmentApprox(Alignment a, Alignment b) {
  expect(a.x, closeTo(b.x, _eps), reason: 'x: $a vs $b');
  expect(a.y, closeTo(b.y, _eps), reason: 'y: $a vs $b');
}
