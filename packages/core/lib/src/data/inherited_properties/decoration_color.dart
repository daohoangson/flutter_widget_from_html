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
Color? _resolveDecorationColor(InheritedProperties resolved) {
  for (InheritedProperties? p = resolved; p != null; p = p.parent) {
    final color = p._getOwn<TextStyleDecorationColor>();
    if (color != null) {
      return color.value.getValue(p);
    }

    final line = p._getOwn<TextStyleDecorationLine>();
    if (line != null && line.value != TextDecoration.none) {
      return CssColor.current().getValue(p);
    }
  }

  return null;
}
