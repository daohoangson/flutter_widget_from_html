part of '../core_ops.dart';

const kTagFont = 'font';
const kAttributeFontColor = 'color';
const kAttributeFontFace = 'face';
const kAttributeFontSize = 'size';

const kCssFontFamily = 'font-family';

const kCssFontSize = 'font-size';
const kCssFontSizeXxLarge = 'xx-large';
const kCssFontSizeXxxLarge = 'xxx-large';
const kCssFontSizeXLarge = 'x-large';
const kCssFontSizeLarge = 'large';
const kCssFontSizeMedium = 'medium';
const kCssFontSizeSmall = 'small';
const kCssFontSizeXSmall = 'x-small';
const kCssFontSizeXxSmall = 'xx-small';
const kCssFontSizeLarger = 'larger';
const kCssFontSizeSmaller = 'smaller';
const _fontSizes = [
  kCssFontSizeXSmall,
  kCssFontSizeSmall,
  kCssFontSizeMedium,
  kCssFontSizeLarge,
  kCssFontSizeXLarge,
  kCssFontSizeXxLarge,
  kCssFontSizeXxxLarge,
];

const kCssFontStyle = 'font-style';
const kCssFontStyleItalic = 'italic';
const kCssFontStyleNormal = 'normal';

const kCssFontWeight = 'font-weight';
const kCssFontWeightBold = 'bold';
const kCssFontWeightBolder = 'bolder';
const kCssFontWeightLighter = 'lighter';
const kCssFontWeightNormal = 'normal';

extension TagFont on WidgetFactory {
  BuildOp get tagFont => const BuildOp.v2(
        debugLabel: kTagFont,
        defaultStyles: _defaultStyles,
        priority: Priority.tagFont,
      );

  static StylesMap _defaultStyles(dom.Element element) {
    final attrs = element.attributes;
    final color = attrs[kAttributeFontColor];
    final fontFace = attrs[kAttributeFontFace];
    final fontSize = _parseFontSize(attrs[kAttributeFontSize]);
    return {
      if (color != null) kCssColor: color,
      if (fontFace != null) kCssFontFamily: fontFace,
      if (fontSize != null) kCssFontSize: fontSize,
    };
  }
}

// HTML's legacy font size accepts ASCII whitespace and an integer prefix.
// Two digits after leading zeroes are enough to determine the clamped size.
final _fontSizePrefix = RegExp(r'^[\t\n\f\r ]*([+-]?)0*([0-9]{1,2})');

String? _parseFontSize(String? value) {
  final match = value == null ? null : _fontSizePrefix.firstMatch(value);
  if (match == null) {
    return null;
  }

  final magnitude = int.parse(match[2]!);
  final size = switch (match[1]) {
    '+' => 3 + magnitude,
    '-' => 3 - magnitude,
    _ => magnitude,
  };
  return _fontSizes[size.clamp(1, _fontSizes.length) - 1];
}
