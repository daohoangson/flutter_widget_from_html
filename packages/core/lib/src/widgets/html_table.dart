import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';

import 'css_sizing.dart';

/// A TABLE widget.
class HtmlTable extends MultiChildRenderObjectWidget {
  /// The table border sides.
  final Border? border;

  /// Controls whether to collapse borders.
  ///
  /// Default: `false`.
  final bool borderCollapse;

  /// The gap between borders.
  ///
  /// Default: `0.0`.
  final double borderSpacing;

  /// The space between the table border and its cells.
  ///
  /// Default: [EdgeInsets.zero].
  final EdgeInsets padding;

  /// Determines the order to lay children out horizontally.
  ///
  /// Default: [TextDirection.ltr].
  final TextDirection textDirection;

  /// Creates a TABLE widget.
  const HtmlTable({
    this.border,
    this.borderCollapse = false,
    this.borderSpacing = 0.0,
    required super.children,
    this.padding = EdgeInsets.zero,
    this.textDirection = TextDirection.ltr,
    super.key,
  });

  @override
  RenderObject createRenderObject(BuildContext context) {
    final hint = context.dependOnInheritedWidgetOfExactType<CssSizingHint>();
    return _TableRenderObject(
      border,
      textDirection,
      borderCollapse: borderCollapse,
      borderSpacing: borderSpacing,
      maxWidth: hint?.maxWidth,
      minWidth: hint?.minWidth,
      padding: padding,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty('border', border, defaultValue: null));
    properties.add(
      FlagProperty(
        'borderCollapse',
        value: borderCollapse,
        defaultValue: false,
        ifTrue: 'borderCollapse: true',
      ),
    );
    properties
        .add(DoubleProperty('borderSpacing', borderSpacing, defaultValue: 0.0));
    properties.add(
      DiagnosticsProperty('padding', padding, defaultValue: EdgeInsets.zero),
    );
    properties.add(
      DiagnosticsProperty(
        'textDirection',
        textDirection,
        defaultValue: TextDirection.ltr,
      ),
    );
  }

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    final hint = context.dependOnInheritedWidgetOfExactType<CssSizingHint>();
    (renderObject as _TableRenderObject)
      ..setBorder(border)
      ..setBorderCollapse(borderCollapse)
      ..setBorderSpacing(borderSpacing)
      ..setMaxWidth(hint?.maxWidth)
      ..setMinWidth(hint?.minWidth)
      ..setPadding(padding)
      ..setTextDirection(textDirection);
  }
}

/// A table caption widget.
class HtmlTableCaption extends HtmlTableCell {
  /// Creates a table caption widget.
  const HtmlTableCaption({
    required super.child,
    required super.columnSpan,
    required int rowIndex,
    super.key,
  }) : super._(
          columnStart: 0,
          isCaption: true,
          rowStart: rowIndex,
        );
}

/// A TD (table cell) widget.
class HtmlTableCell extends ParentDataWidget<_TableCellData> {
  /// The cell border sides.
  final Border? border;

  /// The number of columns this cell should span.
  final int columnSpan;

  /// The column index this cell should start.
  final int columnStart;

  /// The number of rows this cell should span.
  final int rowSpan;

  /// The row index this cell should start.
  final int rowStart;

  /// The cell width.
  final CssSizingValue? width;

  final bool _isCaption;

  /// Creates a TD (table cell) widget.
  const factory HtmlTableCell({
    Border? border,
    required Widget child,
    int columnSpan,
    required int columnStart,
    Key? key,
    int rowSpan,
    required int rowStart,
    CssSizingValue? width,
  }) = HtmlTableCell._;

  const HtmlTableCell._({
    this.border,
    required super.child,
    this.columnSpan = 1,
    required this.columnStart,
    bool isCaption = false,
    super.key,
    this.rowSpan = 1,
    required this.rowStart,
    this.width,
  })  : assert(columnSpan >= 1),
        assert(columnStart >= 0),
        assert(rowSpan >= 1),
        assert(rowStart >= 0),
        _isCaption = isCaption;

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as _TableCellData;
    var needsLayout = false;

    if (data.border != border) {
      data.border = border;
      needsLayout = true;
    }

    if (data.columnSpan != columnSpan) {
      data.columnSpan = columnSpan;
      needsLayout = true;
    }

    if (data.columnStart != columnStart) {
      data.columnStart = columnStart;
      needsLayout = true;
    }

    if (data.isCaption != _isCaption) {
      data.isCaption = _isCaption;
      needsLayout = true;
    }

    if (data.rowStart != rowStart) {
      data.rowStart = rowStart;
      needsLayout = true;
    }

    if (data.rowSpan != rowSpan) {
      data.rowSpan = rowSpan;
      needsLayout = true;
    }

    if (data.width != width) {
      data.width = width;
      needsLayout = true;
    }

    if (needsLayout) {
      final parent = renderObject.parent;
      if (parent is RenderObject) {
        parent.markNeedsLayout();
      }
    }
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty('border', border, defaultValue: null));
    properties.add(IntProperty('columnSpan', columnSpan, defaultValue: 1));
    properties.add(IntProperty('columnStart', columnStart));
    properties.add(IntProperty('rowSpan', rowSpan, defaultValue: 1));
    properties.add(IntProperty('rowStart', rowStart));
    properties.add(DiagnosticsProperty('width', width, defaultValue: null));
  }

  @override
  Type get debugTypicalAncestorWidgetClass => HtmlTable;
}

// Runs as in release mode: in debug, a descendant without dry layout support
// (e.g. `RenderImage` baseline) throws midway and leaves the subtree unusable.
double _getMinIntrinsicWidth(RenderBox box) {
  var wasCheckingIntrinsics = false;
  assert(() {
    wasCheckingIntrinsics = RenderObject.debugCheckingIntrinsics;
    RenderObject.debugCheckingIntrinsics = true;
    return true;
  }());

  try {
    return box.getMinIntrinsicWidth(double.infinity);
  } finally {
    assert(() {
      RenderObject.debugCheckingIntrinsics = wasCheckingIntrinsics;
      return true;
    }());
  }
}

extension on Iterable<double> {
  double get sum => isEmpty ? 0.0 : reduce(_sum);

  static double _sum(double value, double element) => value + element;
}

extension on double {
  bool get isZero {
    const epsilon = .01;
    return this <= epsilon;
  }
}

extension on List<double> {
  void setMaxColumnWidths(
    _TableRenderObject tro,
    _TableCellData data,
    double calculatedWidth, {
    List<bool>? isAuto,
  }) {
    final start = data.columnStart;
    final end = start + data.columnSpan;

    if (calculatedWidth.isNaN) {
      for (var column = start; column < end; column++) {
        if (this[column].isZero) {
          this[column] = double.nan;
        }
      }
      return;
    }

    // make sure the columns have enough width for the child
    // a colspan only adds what its columns are missing
    final columnWidths = _TableRenderLayouter.expandValues(
      getRange(start, end).toList(growable: false),
      isAuto: isAuto?.getRange(start, end),
      required: calculatedWidth - tro._calculateColumnGaps(data),
    );
    setRange(start, end, columnWidths);
  }

  double sumRange(_TableCellData data) =>
      getRange(data.columnStart, data.columnStart + data.columnSpan).sum;
}

class _TableCellData extends ContainerBoxParentData<RenderBox> {
  Border? border;
  int columnSpan = 1;
  int columnStart = 0;
  bool isCaption = false;
  int rowSpan = 1;
  int rowStart = 0;
  CssSizingValue? width;

  double calculateHeight(_TableRenderObject tro, List<double> heights) {
    final gaps = tro._calculateRowGaps(this);
    return heights.getRange(rowStart, rowStart + rowSpan).sum + gaps;
  }

  double calculateWidth(_TableRenderObject tro, List<double> widths) {
    final gaps = tro._calculateColumnGaps(this);
    return widths.getRange(columnStart, columnStart + columnSpan).sum + gaps;
  }

  double calculateX(_TableRenderObject tro, List<double> widths) {
    final gaps = (columnStart + 1) * tro.columnGap;
    return widths.getRange(0, columnStart).sum + gaps;
  }

  double calculateY(_TableRenderObject tro, List<double> heights) {
    final padding = isCaption ? .0 : tro.paddingTop;
    final gaps = (rowStart + 1) * tro.rowGap;
    return padding + heights.getRange(0, rowStart).sum + gaps;
  }
}

class _TableRenderLayout {
  final Rect cellRect;
  final Size totalSize;

  const _TableRenderLayout(this.cellRect, this.totalSize);

  static const _TableRenderLayout zero =
      _TableRenderLayout(Rect.zero, Size.zero);
}

class _TableRenderLayouter {
  final BoxConstraints constraints;
  final ChildLayouter layouter;
  final _TableRenderObject tro;

  _TableRenderLayouter(this.tro, this.constraints)
      : layouter = ChildLayoutHelper.layoutChild;

  _TableRenderLayouter.dry(this.tro, this.constraints)
      : layouter = ChildLayoutHelper.dryLayoutChild;

  Logger get logger => tro.logger;

  _TableRenderLayout compute(RenderBox? firstChild) {
    if (firstChild == null) {
      return _TableRenderLayout(Rect.zero, constraints.smallest);
    }

    final step1 = step1Prepare(firstChild);
    final step2 = step2NaiveColumnWidths(step1);
    final step3 = step3MinIntrinsicWidth(step2);
    final step4 = step4ChildSizesAndRowHeights(step3);
    return step5CalculateChildrenOffsetMaybeRelayout(step4);
  }

  _TableDataStep1 step1Prepare(RenderBox firstChild) {
    final cells = <_TableCellData>[];
    final children = <RenderBox>[];
    int columnCount = 0;
    int rowCount = 0;
    RenderBox? child = firstChild;
    while (child != null) {
      final data = child.parentData! as _TableCellData;
      children.add(child);
      cells.add(data);

      columnCount = max(columnCount, data.columnStart + data.columnSpan);
      rowCount = max(rowCount, data.rowStart + data.rowSpan);

      child = data.nextSibling;
    }

    final columnGapsSum = (columnCount + 1) * tro.columnGap;
    final gapsAndPaddings = tro.paddingLeft + columnGapsSum + tro.paddingRight;

    // calculate the available width if possible
    // this may be null if table is inside a horizontal scroll view
    double? availableWidth;
    final maxWidth = tro._maxWidth ?? constraints.maxWidth;
    if (maxWidth.isFinite && maxWidth > 0) {
      availableWidth = maxWidth - gapsAndPaddings;
    }

    // calculate the required width if specified (null by default)
    double? requiredWidth;
    final minWidth = tro._minWidth ?? constraints.minWidth;
    if (minWidth.isFinite && minWidth > 0) {
      requiredWidth = minWidth - gapsAndPaddings;
    }

    return _TableDataStep1(
      availableWidth: availableWidth,
      cells: cells,
      children: children,
      columnCount: columnCount,
      requiredWidth: requiredWidth,
      rowCount: rowCount,
    );
  }

  _TableDataStep2 step2NaiveColumnWidths(_TableDataStep1 step1) {
    final cells = step1.cells;
    final naiveColumnWidths = List.filled(step1.columnCount, .0);

    final tableWidth =
        step1.requiredWidth ?? step1.availableWidth ?? double.infinity;
    for (final data in cells) {
      final cellWidth = data.width?.clamp(0, tableWidth);
      if (cellWidth != null && cellWidth.isFinite) {
        naiveColumnWidths.setMaxColumnWidths(tro, data, cellWidth);
      }
    }

    return _TableDataStep2(
      step1,
      naiveColumnWidths: naiveColumnWidths
          .map<double?>((v) => !v.isZero ? v : null)
          .toList(growable: false),
    );
  }

  _TableDataStep3 step3MinIntrinsicWidth(_TableDataStep2 step2) {
    final step1 = step2.step1;
    final availableWidth = step1.availableWidth;
    final cells = step1.cells;
    final children = step1.children;

    final cellSizes = List<Size?>.filled(children.length, null);
    final childMinWidths = List<double?>.filled(children.length, null);
    final maxColumnWidths =
        step2.naiveColumnWidths.map((v) => v ?? .0).toList();
    final naiveFits =
        availableWidth == null || maxColumnWidths.sum <= availableWidth;
    // keep naive values unless they overflow together (e.g. 600px email layout)
    final minColumnWidths =
        naiveFits ? [...maxColumnWidths] : List.filled(step1.columnCount, .0);

    // the current algorithm prioritizes naive value, then layouter value as column width
    // it only considers min value when the columns don't fit
    var columnWidths = maxColumnWidths;
    final isAuto = step2.isAuto;
    // single column cells go first, a colspan then fills what is missing
    final indices = [
      for (var i = 0; i < cells.length; i++)
        if (cells[i].columnSpan == 1) i,
      for (var i = 0; i < cells.length; i++)
        if (cells[i].columnSpan > 1) i,
    ];

    var shouldLoop = true;
    while (shouldLoop) {
      shouldLoop = false;

      for (final i in indices) {
        final child = children[i];
        final data = cells[i];

        if (cellSizes[i] == null) {
          // side effect
          // layout cells for the initial width
          final layoutSize = layouter(child, constraints);
          cellSizes[i] = layoutSize;
          maxColumnWidths.setMaxColumnWidths(
            tro,
            data,
            layoutSize.width,
            isAuto: isAuto,
          );
          logger.fine('[3] Got child#$i $layoutSize@$constraints');
          shouldLoop = true;
        }

        if (!shouldLoop && childMinWidths[i] == null) {
          // do not re-consider min width if we measured it already
          // or if max width has just been made available
          double? childMinWidth = double.nan;
          try {
            childMinWidth = step3GetMinIntrinsicWidthIfNeeded(
              step2,
              child: child,
              data: data,
              columnWidths: columnWidths,
              maxColumnWidths: maxColumnWidths,
              minColumnWidths: minColumnWidths,
            );
            if (childMinWidth != null) {
              logger.finer('Got child#$i min width: $childMinWidth');
            }
          } catch (error, stackTrace) {
            final message = "Could not measure child#$i min intrinsic width";
            logger.warning(message, error, stackTrace);
          }
          if (childMinWidth != null) {
            childMinWidths[i] = childMinWidth;
            minColumnWidths.setMaxColumnWidths(
              tro,
              data,
              childMinWidth,
              isAuto: isAuto,
            );
            shouldLoop = true;
          }
        }
      }

      if (availableWidth != null) {
        columnWidths = redistributeValues(
          available: availableWidth,
          maxValues: maxColumnWidths,
          minValues: minColumnWidths,
        );
      }
    }

    final requiredWidth = step1.requiredWidth;
    if (requiredWidth != null) {
      // a table with a width fills it but never overflows, even with a long word
      columnWidths = expandValues(
        columnWidths,
        isAuto: isAuto,
        required: requiredWidth,
      );
      if (availableWidth != null) {
        columnWidths = shrinkValues(
          columnWidths,
          isAuto: isAuto,
          available: availableWidth,
        );
      }
    }

    return _TableDataStep3(
      step2,
      columnWidths: columnWidths,
    );
  }

  double? step3GetMinIntrinsicWidthIfNeeded(
    _TableDataStep2 step2, {
    required RenderBox child,
    required _TableCellData data,
    required List<double> columnWidths,
    required List<double> maxColumnWidths,
    required List<double> minColumnWidths,
  }) {
    final step1 = step2.step1;
    final availableWidth = step1.availableWidth;

    final widthSum = columnWidths.sumRange(data);
    final maxWidthSum = maxColumnWidths.sumRange(data);
    if (widthSum >= maxWidthSum) {
      // cell has been allocated more than its requested value
      // skip measuring if not absolutely needed because it's expensive

      if (availableWidth == null) {
        // unlimited available space
        return null;
      }

      if (columnWidths.sum <= availableWidth) {
        // current widths are good enough
        return null;
      }

      if (maxWidthSum >= minColumnWidths.sumRange(data)) {
        // another cell in the same column needs wider minimum width already
        return null;
      }
    }

    // table is too crowded
    // get min width to avoid breaking line in the middle of a word
    return _getMinIntrinsicWidth(child);
  }

  _TableDataStep4 step4ChildSizesAndRowHeights(_TableDataStep3 step3) {
    final step2 = step3.step2;
    final step1 = step2.step1;
    final cells = step1.cells;
    final children = step1.children;

    final childSizes = List.filled(children.length, Size.zero);
    final rowHeights = List.filled(step1.rowCount, .0);

    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      final data = cells[i];

      // always re-layout because we cannot be sure whether
      // children will render the same inside an unconstrained and a tight box
      final childWidth = data.calculateWidth(tro, step3.columnWidths);
      final cc1 = BoxConstraints.tightFor(width: childWidth);
      final childSize = layouter(child, cc1);
      logger.fine('[4] Got child#$i $childSize@$cc1');
      childSizes[i] = childSize;

      // distribute cell height across spanned rows
      final rowHeight =
          (childSize.height - tro._calculateRowGaps(data)) / data.rowSpan;
      for (var r = 0; r < data.rowSpan; r++) {
        final row = data.rowStart + r;
        rowHeights[row] = max(rowHeights[row], rowHeight);
      }
    }

    return _TableDataStep4(
      step3,
      childSizes: childSizes,
      rowHeights: rowHeights,
    );
  }

  _TableRenderLayout step5CalculateChildrenOffsetMaybeRelayout(
    _TableDataStep4 step4,
  ) {
    final step3 = step4.step3;
    final step2 = step3.step2;
    final step1 = step2.step1;
    final cells = step1.cells;
    final children = step1.children;

    final columnGapsSum = (step1.columnCount + 1) * tro.columnGap;
    final rowGapsSum = (step1.rowCount + 1) * tro.rowGap;
    final calculatedHeight =
        tro.paddingTop + step4.rowHeights.sum + rowGapsSum + tro.paddingBottom;
    final constraintedHeight = constraints.constrainHeight(calculatedHeight);
    final deltaHeight =
        max(0, (constraintedHeight - calculatedHeight) / step1.rowCount);
    final calculatedWidth = tro.paddingLeft +
        step3.columnWidths.sum +
        columnGapsSum +
        tro.paddingRight;

    var captionHeight = .0;

    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      final data = cells[i];
      var childSize = step4.childSizes[i];

      var childHeight =
          data.calculateHeight(tro, step4.rowHeights) + deltaHeight;
      var childWidth = data.calculateWidth(tro, step3.columnWidths);
      if (childSize.height != childHeight) {
        final cc2 = BoxConstraints.tight(Size(childWidth, childHeight));
        // side effect
        childSize = layouter(child, cc2);
        childHeight = childSize.height;
        childWidth = childSize.width;
        logger.fine('Laid out child#$i at ${childWidth}x$childHeight');
      }

      final calculatedY = data.calculateY(tro, step4.rowHeights);
      if (child.hasSize) {
        final calculatedX = data.calculateX(tro, step3.columnWidths);

        double x;
        switch (tro._textDirection) {
          case TextDirection.ltr:
            x = tro.paddingLeft + calculatedX;
          case TextDirection.rtl:
            x = calculatedWidth - tro.paddingRight - childWidth - calculatedX;
        }

        data.offset = Offset(x, calculatedY);
      }

      if (data.isCaption) {
        captionHeight = max(captionHeight, calculatedY + childHeight);
      }
    }

    return _TableRenderLayout(
      Rect.fromLTWH(
        0,
        captionHeight,
        calculatedWidth,
        calculatedHeight - captionHeight,
      ),
      Size(calculatedWidth, calculatedHeight),
    );
  }

  static List<double> expandValues(
    List<double> values, {
    Iterable<bool>? isAuto,
    required double required,
  }) {
    final extra = required - values.sum;
    if (extra.isZero) {
      return values;
    }

    // like browsers, columns without a width take the extra width first
    final autoIndices = [
      for (final (i, auto) in (isAuto ?? const <bool>[]).indexed)
        if (auto) i,
    ];
    final indices = autoIndices.isNotEmpty
        ? autoIndices
        : List.generate(values.length, (i) => i);
    final indicesSum = indices.map((i) => values[i]).sum;

    final result = [...values];
    for (final i in indices) {
      result[i] += indicesSum.isZero
          ? extra / indices.length
          : extra * values[i] / indicesSum;
    }
    return result;
  }

  static List<double> shrinkValues(
    List<double> values, {
    required Iterable<bool> isAuto,
    required double available,
  }) {
    final sum = values.sum;
    final excess = sum - available;
    if (excess.isZero) {
      return values;
    }

    // columns with a width give way first (e.g. email gutters), then words break
    for (final shrinkAuto in const [false, true]) {
      final indices = [
        for (final (i, auto) in isAuto.indexed)
          if (auto == shrinkAuto) i,
      ];
      final indicesSum = indices.map((i) => values[i]).sum;
      if (indicesSum > excess) {
        final result = [...values];
        for (final i in indices) {
          result[i] -= excess * values[i] / indicesSum;
        }
        return result;
      }
    }

    return values.map((v) => v * available / sum).toList(growable: false);
  }

  static List<double> redistributeValues({
    required double available,
    required List<double> maxValues,
    required List<double> minValues,
  }) {
    final fairValue = available / minValues.length;
    final maxOrFairValues = maxValues
        .map((value) => value.isNaN ? fairValue : value)
        .toList(growable: false);
    final result = minValues.asMap().entries.map(
      (entry) {
        final i = entry.key;
        final minValue = entry.value;
        // minimum may be NaN if there were an error during measurement
        final minOrFairValue = minValue.isNaN ? fairValue : minValue;
        return min(minOrFairValue, maxOrFairValues[i]);
      },
    ).toList(growable: false);
    final remaining = max(.0, available - result.sum);
    if (remaining.isZero) {
      // nothing left to redistribute
      return result;
    }

    final dirties = List.filled(result.length, .0);
    for (var i = 0; i < result.length; i++) {
      dirties[i] = max(.0, maxOrFairValues[i] - result[i]);
    }
    final dirtySum = dirties.sum;
    if (dirtySum.isZero) {
      // no dirty value that needs adjusting
      return result;
    }

    for (var i = 0; i < dirties.length; i++) {
      if (dirties[i].isZero) {
        continue;
      }

      // calculate delta using weighted distribution
      // e.g. if a value has larger difference, it will grow more
      final delta = dirties[i] / dirtySum * remaining;
      result[i] = min(maxOrFairValues[i], result[i] + delta);
    }

    return result;
  }
}

@immutable
class _TableDataStep1 {
  final double? availableWidth;
  final List<_TableCellData> cells;
  final List<RenderBox> children;
  final int columnCount;
  final double? requiredWidth;
  final int rowCount;

  const _TableDataStep1({
    required this.availableWidth,
    required this.cells,
    required this.children,
    required this.columnCount,
    required this.requiredWidth,
    required this.rowCount,
  });
}

@immutable
class _TableDataStep2 {
  final _TableDataStep1 step1;

  final List<double?> naiveColumnWidths;

  const _TableDataStep2(
    this.step1, {
    required this.naiveColumnWidths,
  });

  List<bool> get isAuto =>
      naiveColumnWidths.map((v) => v == null).toList(growable: false);
}

@immutable
class _TableDataStep3 {
  final _TableDataStep2 step2;

  final List<double> columnWidths;

  const _TableDataStep3(
    this.step2, {
    required this.columnWidths,
  });
}

@immutable
class _TableDataStep4 {
  final _TableDataStep3 step3;

  final List<Size> childSizes;
  final List<double> rowHeights;

  const _TableDataStep4(
    this.step3, {
    required this.childSizes,
    required this.rowHeights,
  });
}

class _TableRenderObject extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TableCellData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TableCellData> {
  final Logger logger;
  static int loggers = 0;

  _TableRenderObject(
    this._border,
    this._textDirection, {
    required double borderSpacing,
    required bool borderCollapse,
    required double? maxWidth,
    required double? minWidth,
    required EdgeInsets padding,
  })  : logger = Logger('fwfh.HtmlTable${loggers++}'),
        _borderCollapse = borderCollapse,
        _borderSpacing = borderSpacing,
        _maxWidth = maxWidth,
        _minWidth = minWidth,
        _padding = padding;

  Border? _border;
  void setBorder(Border? v) {
    if (v != _border) {
      _border = v;
      markNeedsLayout();
    }
  }

  bool _borderCollapse;
  void setBorderCollapse(bool v) {
    if (v != _borderCollapse) {
      _borderCollapse = v;
      markNeedsLayout();
    }
  }

  double _borderSpacing;
  void setBorderSpacing(double v) {
    if (v != _borderSpacing) {
      _borderSpacing = v;
      markNeedsLayout();
    }
  }

  var _layout = _TableRenderLayout.zero;

  double? _maxWidth;
  void setMaxWidth(double? v) {
    if (v != _maxWidth) {
      _maxWidth = v;
      markNeedsLayout();
    }
  }

  double? _minWidth;
  void setMinWidth(double? v) {
    if (v != _minWidth) {
      _minWidth = v;
      markNeedsLayout();
    }
  }

  EdgeInsets _padding;
  void setPadding(EdgeInsets v) {
    if (v != _padding) {
      _padding = v;
      markNeedsLayout();
    }
  }

  TextDirection _textDirection;
  void setTextDirection(TextDirection v) {
    if (v != _textDirection) {
      _textDirection = v;
      markNeedsLayout();
    }
  }

  double get columnGap {
    final border = _border;
    return border != null && _borderCollapse
        ? (border.left.width * -1.0)
        : _borderSpacing;
  }

  double get paddingBottom => (_border?.bottom.width ?? 0.0) + _padding.bottom;

  double get paddingLeft => (_border?.left.width ?? 0.0) + _padding.left;

  double get paddingRight => (_border?.right.width ?? 0.0) + _padding.right;

  double get paddingTop => (_border?.top.width ?? 0.0) + _padding.top;

  double get rowGap {
    final border = _border;
    return border != null && _borderCollapse
        ? (border.top.width * -1.0)
        : _borderSpacing;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    assert(!debugNeedsLayout);
    double? result;

    var child = firstChild;
    while (child != null) {
      final data = child.parentData! as _TableCellData;

      if (data.rowStart == 0) {
        // only compute cells in the first row
        var candidate = child.getDistanceToActualBaseline(baseline);
        if (candidate != null) {
          candidate += data.offset.dy;
          if (result != null) {
            if (candidate < result) {
              result = candidate;
            }
          } else {
            result = candidate;
          }
        }
      }

      child = data.nextSibling;
    }

    return result;
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    double? result;

    var child = firstChild;
    while (child != null) {
      final data = child.parentData! as _TableCellData;

      if (data.rowStart == 0) {
        // only compute cells in the first row
        // use the child's dry baseline with loosened constraints
        // since exact cell constraints require full table layout
        final candidate = child.getDryBaseline(constraints.loosen(), baseline);
        if (candidate != null) {
          final adjusted = candidate + paddingTop + rowGap;
          if (result != null) {
            if (adjusted < result) {
              result = adjusted;
            }
          } else {
            result = adjusted;
          }
        }
      }

      child = data.nextSibling;
    }

    return result;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _TableRenderLayouter.dry(this, constraints).compute(firstChild).totalSize;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) {
    final cellRect = _layout.cellRect;
    if (!cellRect.isEmpty) {
      _border?.paint(context.canvas, cellRect.shift(offset));
    }

    var child = firstChild;
    while (child != null) {
      final data = child.parentData! as _TableCellData;
      final o = data.offset + offset;
      final s = child.size;
      context.paintChild(child, o);

      final borderRect = Rect.fromLTWH(o.dx, o.dy, s.width, s.height);
      data.border?.paint(context.canvas, borderRect);

      child = data.nextSibling;
    }
  }

  @override
  void performLayout() {
    final layouter = _TableRenderLayouter(this, constraints);
    _layout = layouter.compute(firstChild);
    size = constraints.constrain(_layout.totalSize);
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TableCellData) {
      child.parentData = _TableCellData();
    }
  }

  double _calculateColumnGaps(_TableCellData data) {
    return (data.columnSpan - 1) * columnGap;
  }

  double _calculateRowGaps(_TableCellData data) {
    return (data.rowSpan - 1) * rowGap;
  }
}
