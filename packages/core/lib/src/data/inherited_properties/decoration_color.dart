part of '../../core_data.dart';

TextStyle _prepareDecorationColor(
  TextStyle style,
  InheritedProperties resolved,
) {
  if ((style.decoration ?? TextDecoration.none) == TextDecoration.none) {
    return style;
  }

  final decorationColor = _resolveDecorationColor(resolved);
  if (decorationColor == null) {
    return style;
  }

  return style.copyWith(
    debugLabel: 'fwfh: text-decoration-color',
    decorationColor: decorationColor,
  );
}

/// Resolves the color on the nearest element that declares it or draws a line:
/// `currentcolor` is the text color of that element, not of its descendants.
///
/// Flutter paints all lines in one color, so an explicit ancestor color wins
/// over `currentcolor` unless the nearer lines cover all of the ancestor's.
Color? _resolveDecorationColor(InheritedProperties resolved) {
  var lines = TextDecoration.none;
  Color? lineColor;

  for (InheritedProperties? p = resolved; p != null; p = p.parent) {
    final color = p._getOwn<TextStyleDecorationColor>()?.value;
    if (lines == TextDecoration.none) {
      if (color != null) {
        return color.getValue(p);
      }
    } else if (color != null || p.parent == null) {
      final isCovered =
          lines.contains(p._style.decoration ?? TextDecoration.none);
      final explicitColor =
          color != null ? color.rawValue : p._style.decorationColor;
      return isCovered ? lineColor : explicitColor ?? lineColor;
    }

    final line = p._getOwn<TextStyleDecorationLine>()?.value;
    if (line != null && line != TextDecoration.none) {
      lineColor ??= CssColor.current().getValue(p);
      lines = TextDecoration.combine([lines, line]);
    }
  }

  return lineColor;
}
