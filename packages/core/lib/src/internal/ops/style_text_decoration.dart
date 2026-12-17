part of '../core_ops.dart';

const kCssTextDecoration = 'text-decoration';
const kCssTextDecorationColor = 'text-decoration-color';
const kCssTextDecorationThickness = 'text-decoration-thickness';
const kCssTextDecorationWidth = 'text-decoration-width';

const kCssTextDecorationLine = 'text-decoration-line';
const kCssTextDecorationLineThrough = 'line-through';
const kCssTextDecorationNone = 'none';
const kCssTextDecorationOverline = 'overline';
const kCssTextDecorationUnderline = 'underline';

void textDecorationApply(BuildTree tree, css.Declaration style) {
  TextDecorationLine? mergedLine;

  for (final value in style.values) {
    if (style.property == kCssTextDecoration ||
        style.property == kCssTextDecorationLine) {
      final line = TextDecorationLine.tryParse(value);
      if (line != null) {
        mergedLine = TextDecorationLine(
          over: line.over ?? mergedLine?.over,
          strike: line.strike ?? mergedLine?.strike,
          under: line.under ?? mergedLine?.under,
        );
        continue;
      }
    }

    if (style.property == kCssTextDecoration ||
        style.property == kCssTextDecorationStyle) {
      final tds = tryParseTextDecorationStyle(value);
      if (tds != null) {
        tree.inherit(textDecorationStyle, tds);
        continue;
      }
    }

    if (style.property == kCssTextDecoration ||
        style.property == kCssTextDecorationColor) {
      final color = tryParseColor(value);
      if (color != null) {
        tree.inherit(textDecorationColor, color);
        continue;
      }
    }

    if (style.property == kCssTextDecoration ||
        style.property == kCssTextDecorationThickness ||
        style.property == kCssTextDecorationWidth) {
      final length = tryParseCssLength(value);
      if (length != null && length.unit == CssLengthUnit.percentage) {
        tree.inherit(textDecorationThickness, length.number / 100.0);
        continue;
      }
    }
  }

  if (mergedLine != null) {
    tree.inherit(
      textDecorationLine,
      TextDecorationLine(
        over: mergedLine.over ?? false,
        strike: mergedLine.strike ?? false,
        under: mergedLine.under ?? false,
      ),
    );
  }
}

InheritedProperties textDecorationColor(
  InheritedProperties resolving,
  CssColor value,
) =>
    resolving.copyWith(value: TextStyleDecorationColor(value));

InheritedProperties textDecorationLine(
  InheritedProperties resolving,
  TextDecorationLine value,
) {
  final parent = resolving.parent?.get<TextStyle>()?.decoration;
  final parentOverline = parent?.contains(TextDecoration.overline) == true;
  final parentLineThrough =
      parent?.contains(TextDecoration.lineThrough) == true;
  final parentUnderline = parent?.contains(TextDecoration.underline) == true;

  final current = resolving.get<TextStyle>()?.decoration;
  final currentOverline = current?.contains(TextDecoration.overline) == true;
  final currentLineThrough =
      current?.contains(TextDecoration.lineThrough) == true;
  final currentUnderline = current?.contains(TextDecoration.underline) == true;

  final list = <TextDecoration>[];
  if (parentOverline || (value.over ?? currentOverline)) {
    // 1. Honor parent's styling if the line decoration is turned on
    // 2. Then apply incoing value (if set)
    // 3. Finally fallback to the current styling
    //
    // According to https://developer.mozilla.org/en-US/docs/Web/CSS/text-decoration
    // > Text decorations are drawn across descendant text elements.
    // > This means that if an element specifies a text decoration,
    // > then a child element can't remove the decoration.
    list.add(TextDecoration.overline);
  }
  if (parentLineThrough || (value.strike ?? currentLineThrough)) {
    list.add(TextDecoration.lineThrough);
  }
  if (parentUnderline || (value.under ?? currentUnderline)) {
    list.add(TextDecoration.underline);
  }

  final combined = TextDecoration.combine(list);
  return resolving.copyWith(
    style: TextStyle(
      decoration: combined,
      debugLabel: 'fwfh: $kCssTextDecorationLine',
    ),
    value: TextStyleDecorationLine(
      TextDecoration.combine([
        if (value.over == true) TextDecoration.overline,
        if (value.strike == true) TextDecoration.lineThrough,
        if (value.under == true) TextDecoration.underline,
      ]),
    ),
  );
}

InheritedProperties textDecorationStyle(
  InheritedProperties resolving,
  TextDecorationStyle value,
) =>
    resolving.copyWith(
      style: TextStyle(
        decorationStyle: value,
        debugLabel: 'fwfh: $kCssTextDecorationStyle',
      ),
    );

InheritedProperties textDecorationThickness(
  InheritedProperties resolving,
  double value,
) =>
    resolving.copyWith(
      style: TextStyle(
        decorationThickness: value,
        debugLabel: 'fwfh: $kCssTextDecorationThickness',
      ),
    );

@immutable
class TextDecorationLine {
  final bool? over;
  final bool? strike;
  final bool? under;

  const TextDecorationLine({
    this.over,
    this.strike,
    this.under,
  });

  static TextDecorationLine? tryParse(css.Expression expression) {
    if (expression is css.LiteralTerm) {
      switch (expression.valueAsString) {
        case kCssTextDecorationLineThrough:
          return const TextDecorationLine(strike: true);
        case kCssTextDecorationNone:
          return const TextDecorationLine(
            over: false,
            strike: false,
            under: false,
          );
        case kCssTextDecorationOverline:
          return const TextDecorationLine(over: true);
        case kCssTextDecorationUnderline:
          return const TextDecorationLine(under: true);
      }
    }

    return null;
  }
}
