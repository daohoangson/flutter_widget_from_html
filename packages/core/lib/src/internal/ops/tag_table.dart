part of '../core_ops.dart';

const kTagTable = 'table';
const kTagTableRow = 'tr';
const kTagTableHeaderGroup = 'thead';
const kTagTableRowGroup = 'tbody';
const kTagTableFooterGroup = 'tfoot';
const kTagTableHeaderCell = 'th';
const kTagTableCell = 'td';
const kTagTableCaption = 'caption';

const kAttributeBgColor = 'bgcolor';
const kAttributeBorder = 'border';
const kAttributeCellPadding = 'cellpadding';
const kAttributeColspan = 'colspan';
const kAttributeCellSpacing = 'cellspacing';
const kAttributeRowspan = 'rowspan';
const kAttributeValign = 'valign';
const kAttributeWidth = 'width';

const kCssBorderCollapse = 'border-collapse';
const kCssBorderCollapseCollapse = 'collapse';
const kCssBorderCollapseSeparate = 'separate';
const kCssBorderSpacing = 'border-spacing';

const kCssDisplayTable = 'table';
const kCssDisplayTableRow = 'table-row';
const kCssDisplayTableHeaderGroup = 'table-header-group';
const kCssDisplayTableRowGroup = 'table-row-group';
const kCssDisplayTableFooterGroup = 'table-footer-group';
const kCssDisplayTableCell = 'table-cell';
const kCssDisplayTableCaption = 'table-caption';

class TagTable {
  static const _displayValues = {
    kCssDisplayBlock,
    'contents',
    kCssDisplayFlex,
    'flow-root',
    'grid',
    'initial',
    kCssDisplayInline,
    kCssDisplayInlineBlock,
    'inline-flex',
    'inline-grid',
    'inline-table',
    'list-item',
    kCssDisplayNone,
    kCssDisplayTable,
    kCssDisplayTableCaption,
    kCssDisplayTableCell,
    'table-column',
    'table-column-group',
    kCssDisplayTableFooterGroup,
    kCssDisplayTableHeaderGroup,
    kCssDisplayTableRow,
    kCssDisplayTableRowGroup,
    'unset',
  };

  final WidgetFactory wf;

  late final BuildOp borderOp;
  late final BuildOp cellPaddingOp;
  late final BuildOp tableOp;

  TagTable(this.wf) {
    borderOp = const BuildOp.v2(
      debugLabel: '$kTagTable--$kAttributeBorder',
      defaultStyles: _borderDefaultStyles,
      onVisitChild: _onBorderChild,
      priority: Priority.tagTableAttributeBorder,
    );

    cellPaddingOp = const BuildOp.v2(
      debugLabel: '$kTagTable--$kAttributeCellPadding',
      onVisitChild: _onCellPaddingChild,
      priority: Priority.tagTableAttributeCellPadding,
    );

    tableOp = BuildOp(
      debugLabel: kTagTable,
      onParsed: _onTableParsed,
      onRenderBlock: _onTableRenderBlock,
      onVisitChild: _onTableChild,
      priority: Early.tagTableRenderBlock,
    );
  }

  Widget _onTableRenderBlock(
    BuildTree tableTree,
    WidgetPlaceholder placeholder,
  ) {
    final data = _tableData(tableTree);

    _prepareHtmlTableCaptionBuilders(data);
    _prepareHtmlTableCellBuilders(tableTree, data.header);
    for (final body in data.bodies) {
      _prepareHtmlTableCellBuilders(tableTree, body);
    }
    _prepareHtmlTableCellBuilders(tableTree, data.footer);
    if (data.builders.isEmpty) {
      return placeholder;
    }

    final border = tryParseBorder(tableTree);
    final borderCollapse = tableTree.getStyle(kCssBorderCollapse)?.term;
    final borderSpacingExpression =
        tableTree.getStyle(kCssBorderSpacing)?.value;
    final borderSpacing = borderSpacingExpression != null
        ? tryParseCssLength(borderSpacingExpression)
        : null;

    // the padding goes inside the border, collapsed tables have none
    StylePadding.skip(tableTree);
    final padding = borderCollapse == kCssBorderCollapseCollapse
        ? null
        : tryParseCssLengthBox(tableTree, kCssPadding);

    final layoutBuilder = HtmlLayoutBuilder(
      builder: (context, bc) {
        final resolved = tableTree.inheritanceResolvers.resolve(context);
        Widget built = ValignBaselineContainer(
          child: HtmlTable(
            border: border.getBorder(resolved),
            borderCollapse: borderCollapse == kCssBorderCollapseCollapse,
            borderRadius: border.getBorderRadius(resolved),
            borderSpacing: borderSpacing?.getValue(resolved) ?? 0.0,
            padding: padding != null
                ? _paddingEdgeInsets(padding, resolved)
                : EdgeInsets.zero,
            textDirection: resolved.directionOrLtr,
            children: List.from(
              data.builders
                  .map((builder) => builder(context))
                  .where(_htmlTableCellIsNotNull),
              growable: false,
            ),
          ),
        );

        // provide hints to size the columns properly
        built = CssSizingHint(
          maxWidth: bc.maxWidth,
          minWidth: bc.minWidth,
          child: built,
        );

        if (bc.maxWidth.isFinite) {
          built = wf.buildHorizontalScrollView(tableTree, built) ?? built;
        }

        return built;
      },
    );

    return WidgetPlaceholder(debugLabel: kTagTable, child: layoutBuilder);
  }

  void _prepareHtmlTableCaptionBuilders(_TagTableData data) {
    for (final child in data.captions) {
      final rowIndex = data.rows;
      final builderIndex = data.builders.length;
      data.cells[rowIndex] = {0: builderIndex};
      data.columns = max(data.columns, 1);
      data.rows = data.cells.keys.length;

      data.builders.add(
        (_) => HtmlTableCaption(
          columnSpan: data.columns,
          rowIndex: rowIndex,
          child: child,
        ),
      );
    }
  }

  void _prepareHtmlTableCellBuilders(
    BuildTree tableTree,
    _TagTableRowGroup group,
  ) {
    final data = _tableData(tableTree);
    final rowStartOffset = data.rows;
    final rowSpanMax = group.rows.length;
    final isCollapsed = tableTree.getStyle(kCssBorderCollapse)?.term ==
        kCssBorderCollapseCollapse;
    final tableBorder = tryParseBorder(tableTree);

    for (var i = 0; i < group.rows.length; i++) {
      final row = group.rows[i];
      final rowStart = rowStartOffset + i;
      final rowCells = data.cells[rowStart] ??= {};

      for (final cell in row.cells) {
        var columnStart = 0;
        while (rowCells.containsKey(columnStart)) {
          columnStart++;
        }

        final columnSpan = cell.columnSpan > 0 ? cell.columnSpan : 1;
        final rowSpanDefault = cell.rowSpan == 0 ? group.rows.length : 1;
        final rowSpan = min(
          rowSpanMax,
          cell.rowSpan > 0 ? cell.rowSpan : rowSpanDefault,
        );

        final builderIndex = data.builders.length;
        for (var r = 0; r < rowSpan; r++) {
          final rCells = data.cells[rowStart + r] ??= {};
          data.rows = data.cells.length;

          for (var c = 0; c < columnSpan; c++) {
            rCells[columnStart + c] = builderIndex;
          }
        }
        data.columns = max(data.columns, columnStart + 1);
        data.rows = data.cells.keys.length;

        final cellTree = cell.tree;
        final cssBorderParsed = tryParseBorder(cellTree);
        final cssBorder = cssBorderParsed.inherit
            ? tableBorder.copyFrom(cssBorderParsed)
            : cssBorderParsed;
        data.borders[builderIndex] = (context) {
          final resolved = cellTree.inheritanceResolvers.resolve(context);
          // rounded borders cannot be shared
          return cssBorder.getBorderRadius(resolved) == null
              ? cssBorder.getBorder(resolved)
              : null;
        };

        data.builders.add((context) {
          Widget? child = cell.child;

          final resolved = cellTree.inheritanceResolvers.resolve(context);
          var border = cssBorder.getBorder(resolved);
          if (isCollapsed) {
            final tableResolved =
                tableTree.inheritanceResolvers.resolve(context);
            if (tableBorder.getBorder(tableResolved) == null) {
              final collapsed = data.collapseBorder(
                context,
                builderIndex,
                columnSpan: min(columnSpan, data.columns - columnStart),
                columnStart: columnStart,
                isRtl: tableResolved.directionOrLtr == TextDirection.rtl,
                rowSpan: rowSpan,
                rowStart: rowStart,
              );
              border = collapsed ?? border;
            }
          }
          if (border != null) {
            child = wf.buildPadding(cellTree, cell.child, border.dimensions);
          }
          if (child == null) {
            return null;
          }

          final v = cellTree.getStyle(kCssVerticalAlign)?.term;
          if (v == kCssVerticalAlignBaseline) {
            child = ValignBaseline(index: rowStart, child: child);
          }

          return HtmlTableCell(
            border: border,
            borderRadius: cssBorder.getBorderRadius(resolved),
            columnSpan: min(columnSpan, data.columns - columnStart),
            columnStart: columnStart,
            rowSpan: rowSpan,
            rowStart: rowStart,
            width: _cellWidth(cellTree, resolved),
            child: child,
          );
        });
      }
    }
  }

  static CssSizingValue? _cellWidth(
    BuildTree cellTree,
    InheritedProperties resolved,
  ) {
    final input = cellTree.sizingInput;
    final width = input?.preferredWidth;
    if (width == null || width == StyleSizing.k100percent) {
      return null;
    }

    final value = width.getValue(resolved);
    final maxValue = input?.maxWidth?.getValue(resolved);
    if (value != null && maxValue != null && maxValue < value) {
      return CssSizingValue.value(maxValue);
    }

    return width.getSizing(resolved);
  }

  static StylesMap _borderDefaultStyles(dom.Element element) {
    final attrs = element.attributes;
    final border = element.attributeBorder;
    final borderSpacing = tryParseDoubleFromMap(attrs, kAttributeCellSpacing);

    return {
      if (border > 0.0) kCssBorder: '${border}px solid',
      kCssBorderCollapse: kCssBorderCollapseSeparate,
      kCssBorderSpacing: '${borderSpacing ?? 2.0}px',
    };
  }

  static StylesMap _cssBorderInherit(dom.Element _) =>
      {kCssBorder: kCssBorderInherit};

  static String? _getCssDisplayValue(BuildTree tree) {
    final tagDisplay = _getTagDisplayValue(tree.element.localName);
    for (final style in tree.element.styles.reversed) {
      final term = style.term?.toLowerCase();
      if (style.property != kCssDisplay || !_displayValues.contains(term)) {
        continue;
      }

      switch (term) {
        case kCssDisplayNone:
        case 'table-column':
        case 'table-column-group':
          return kCssDisplayNone;
      }

      switch (tagDisplay) {
        case null:
        case kCssDisplayTableCell:
          return term;
        case kCssDisplayTableCaption:
        case kCssDisplayTableRow:
          return tagDisplay;
      }

      return term != kCssDisplayTableRow &&
              term!.startsWith('$kCssDisplayTable-')
          ? term
          : tagDisplay;
    }

    return tagDisplay;
  }

  static String? _getTagDisplayValue(String? localName) {
    switch (localName) {
      case kTagTableRow:
        return kCssDisplayTableRow;
      case kTagTableHeaderGroup:
        return kCssDisplayTableHeaderGroup;
      case kTagTableRowGroup:
        return kCssDisplayTableRowGroup;
      case kTagTableFooterGroup:
        return kCssDisplayTableFooterGroup;
      case kTagTableHeaderCell:
      case kTagTableCell:
        return kCssDisplayTableCell;
      case kTagTableCaption:
        return kCssDisplayTableCaption;
    }

    return null;
  }

  static bool _htmlTableCellIsNotNull(HtmlTableCell? cell) => cell != null;

  static void _onBorderChild(BuildTree tableTree, BuildTree subTree) {
    if (tableTree.element.attributeBorder > 0) {
      switch (subTree.element.localName) {
        case kTagTableCell:
        case kTagTableHeaderCell:
          if (_getCssDisplayValue(subTree) == kCssDisplayTableCell) {
            subTree.register(
              const BuildOp.v2(
                debugLabel: '$kTagTable--$kAttributeBorder--child',
                defaultStyles: _cssBorderInherit,
                priority: Early.tagTableAttributeBorderChild,
              ),
            );
          } else if (subTree.element.parent?.parent?.parent ==
              tableTree.element) {
            // only cells can resolve an inherited border
            subTree.register(
              BuildOp.v2(
                debugLabel: '$kTagTable--$kAttributeBorder--child',
                defaultStyles: (_) => {
                  kCssBorder: '${tableTree.element.attributeBorder}px solid',
                },
                priority: Early.tagTableAttributeBorderChild,
              ),
            );
          }
      }
    }
  }

  static void _onCellPaddingChild(BuildTree tableTree, BuildTree subTree) {
    if (subTree.element.localName == 'td' ||
        subTree.element.localName == 'th') {
      final attrs = tableTree.element.attributes;
      final cellPadding = tryParseDoubleFromMap(attrs, kAttributeCellPadding);
      subTree.register(
        BuildOp(
          debugLabel: '$kTagTable--$kAttributeCellPadding--child',
          defaultStyles: (_) => {kCssPadding: '${cellPadding ?? 1.0}px'},
          priority: Early.tagTableAttributeCellPaddingChild,
        ),
      );
    }
  }

  _TagTableData _tableData(BuildTree tableTree) =>
      tableTree.getNonInherited<_TagTableData>() ??
      tableTree.setNonInherited(_TagTableData(wf));

  void _onTableChild(BuildTree tableTree, BuildTree subTree) {
    if (subTree.element.parent != tableTree.element) {
      return;
    }

    final data = _tableData(tableTree);
    final which = _getCssDisplayValue(subTree);
    switch (which) {
      case kCssDisplayTableCaption:
        subTree.register(
          BuildOp(
            alwaysRenderBlock: true,
            debugLabel: kTagTableCaption,
            onRenderedBlock: (_, block) => data.captions.add(block),
          ),
        );
      case kCssDisplayTableHeaderGroup:
      case kCssDisplayTableRowGroup:
      case kCssDisplayTableFooterGroup:
        final _TagTableRowGroup group;
        switch (which) {
          case kCssDisplayTableHeaderGroup:
            group = data.header;
          case kCssDisplayTableRowGroup:
            group = data.newBody();
          default:
            group = data.footer;
        }
        subTree.register(group._groupOp);
      case kCssDisplayTableRow:
        subTree.register(data.newBody().newRow()._rowOp);
      case kCssDisplayTableCell:
        data.latestBody.latestRow._registerCellOp(subTree);
    }
  }

  static BuildTree _onTableParsed(BuildTree tableTree) {
    StyleBorder.skipSides(tableTree);
    return tableTree;
  }
}

extension on dom.Element {
  double get attributeBorder =>
      tryParseDoubleFromMap(attributes, kAttributeBorder) ?? 0.0;
}

class _TagTableRow {
  final WidgetFactory wf;

  final cells = <_TagTableDataCell>[];

  late final BuildOp _rowOp;
  late final BuildOp _cellOp;
  late final BuildOp _nonCellOp;

  BuildTree? _anonymousTree;

  _TagTableRow(this.wf) {
    _rowOp = BuildOp(
      alwaysRenderBlock: true,
      debugLabel: kTagTableRow,
      onRenderedChildren: _onRowRenderedChildren,
      onVisitChild: _onRowChild,
      priority: Priority.tagTableRow,
    );
    _cellOp = BuildOp(
      alwaysRenderBlock: true,
      debugLabel: kTagTableCell,
      onRenderedBlock: _onCellRenderedBlock,
    );
    _nonCellOp = BuildOp(
      debugLabel: '$kTagTableRow--anonymous',
      onParsed: _onNonCellParsed,
      priority: Late.tagTableNonCell,
    );
  }

  void _onRowChild(BuildTree rowTree, BuildTree cellTree) {
    final e = cellTree.element;
    if (e.parent != rowTree.element) {
      return;
    }

    if (rowTree.getStyle(kCssDisplay)?.term == kCssDisplayNone) {
      return;
    }

    final display = TagTable._getCssDisplayValue(cellTree);
    if (display != kCssDisplayTableCell) {
      if (display != kCssDisplayNone &&
          TagTable._getTagDisplayValue(e.localName) == kCssDisplayTableCell) {
        cellTree.register(_nonCellOp);
      }
      return;
    }

    for (final style in rowTree.styles) {
      // forward all row styles to its cells, this is quite dangerous...
      // except width, which browsers ignore on rows, and display
      if (style.property != kCssWidth && style.property != kCssDisplay) {
        cellTree.styles.add(style);
      }
    }

    _registerCellOp(cellTree);
  }

  /// Moves consecutive TD / TH that are not cells into one anonymous cell.
  ///
  /// https://www.w3.org/TR/CSS22/tables.html#anonymous-boxes
  BuildTree _onNonCellParsed(BuildTree tree) {
    final rowTree = tree.parent;
    final anonymousTree = _anonymousTree ??= _newAnonymousCell(rowTree);

    if (tree.isInline == false) {
      StyleVerticalAlign.skip(tree);
      final block = tree.build();
      if (block != null) {
        anonymousTree.append(WidgetBit.block(anonymousTree, block));
      }
    } else {
      anonymousTree.append(tree);
    }

    return rowTree.sub();
  }

  BuildTree _newAnonymousCell(BuildTree rowTree) {
    final tree = rowTree.sub(element: dom.Element.tag(kTagTableCell));
    for (final style in rowTree.styles) {
      final property = style.property;
      if (property == kCssHeight) {
        // rows grow with their contents
        tree[kCssMinHeight] = style.value?.span?.text ?? '';
      } else if (property.startsWith(kCssBackground) ||
          property.startsWith(kCssBorder)) {
        tree.styles.add(style);
      }
    }
    for (final style in tree.styles) {
      wf.parseStyle(tree, style);
    }
    StyleBorder.skipSides(tree, radiusInsideSides: true);

    late final child = tree.build();
    cells.add(
      _TagTableDataCell(
        tree,
        child: WidgetPlaceholder(
          builder: (_, __) => child,
          debugLabel: '$kTagTableRow--anonymous',
        ),
        columnSpan: 1,
        rowSpan: 1,
      ),
    );

    return tree;
  }

  void _onCellRenderedBlock(BuildTree cellTree, Widget block) {
    _anonymousTree = null;

    final attributes = cellTree.element.attributes;
    cells.add(
      _TagTableDataCell(
        cellTree,
        child: block,
        columnSpan: tryParseIntFromMap(attributes, kAttributeColspan) ?? 1,
        rowSpan: tryParseIntFromMap(attributes, kAttributeRowspan) ?? 1,
      ),
    );
  }

  void _registerCellOp(BuildTree cellTree) {
    if (cellTree.element.attributes.containsKey(kAttributeValign)) {
      cellTree.register(
        const BuildOp.v2(
          debugLabel: kTagTableCell,
          defaultStyles: _cssVerticalAlignFromAttribute,
          priority: Early.tagTableCellValignParsed,
        ),
      );
    }

    cellTree.register(_cellOp);
    StyleBorder.skipSides(cellTree, radiusInsideSides: true);
    StyleSizing.registerBlockOp(cellTree);
  }

  static StylesMap _cssVerticalAlignFromAttribute(dom.Element element) {
    final value = element.attributes[kAttributeValign];
    return value != null ? {kCssVerticalAlign: value} : const {};
  }

  // keep row ops off the only cell, row styles are forwarded to cells already
  static WidgetPlaceholder? _onRowRenderedChildren(
    BuildTree _,
    Iterable<WidgetPlaceholder> children,
  ) =>
      children.length == 1 ? WidgetPlaceholder(child: children.first) : null;
}

class _TagTableRowGroup {
  final WidgetFactory wf;

  final rows = <_TagTableRow>[];

  late final BuildOp _groupOp;

  _TagTableRowGroup(this.wf, String debugLabel) {
    _groupOp = BuildOp(
      debugLabel: debugLabel,
      onVisitChild: _onGroupChild,
      priority: Priority.tagTableRowGroup,
    );
  }

  _TagTableRow get latestRow {
    if (rows.isNotEmpty) {
      return rows.last;
    }

    final row = _TagTableRow(wf);
    rows.add(row);
    return row;
  }

  _TagTableRow newRow() {
    final row = _TagTableRow(wf);
    rows.add(row);
    return row;
  }

  void _onGroupChild(BuildTree groupTree, BuildTree rowTree) {
    if (rowTree.element.parent != groupTree.element) {
      return;
    }
    if (TagTable._getCssDisplayValue(rowTree) != kCssDisplayTableRow) {
      return;
    }

    rowTree.register(newRow()._rowOp);
  }
}

class _TagTableData {
  final WidgetFactory wf;

  final bodies = <_TagTableRowGroup>[];
  final captions = <Widget>[];
  late final footer = _TagTableRowGroup(wf, kCssDisplayTableFooterGroup);
  late final header = _TagTableRowGroup(wf, kCssDisplayTableHeaderGroup);

  final borders = <int, Border? Function(BuildContext context)>{};
  final builders = <HtmlTableCell? Function(BuildContext context)>[];
  final cells = <int, Map<int, int>>{};
  int columns = 0;
  int rows = 0;

  _TagTableData(this.wf);

  _TagTableRowGroup get latestBody =>
      bodies.isNotEmpty ? bodies.last : newBody();

  _TagTableRowGroup newBody() {
    final body = _TagTableRowGroup(wf, kCssDisplayTableRowGroup);
    bodies.add(body);
    return body;
  }

  /// Removes the border sides that adjacent cells render already.
  ///
  /// The wider border wins, then the one closer to the top / start.
  ///
  /// https://www.w3.org/TR/CSS22/tables.html#border-conflict-resolution
  Border? collapseBorder(
    BuildContext context,
    int builderIndex, {
    required int columnSpan,
    required int columnStart,
    required bool isRtl,
    required int rowSpan,
    required int rowStart,
  }) {
    final border = borders[builderIndex]?.call(context);
    if (border == null) {
      return null;
    }

    double width(int row, int column, BorderSide Function(Border) side) {
      final adjacent = borders[cells[row]?[column]]?.call(context);
      return adjacent != null ? side(adjacent).width : 0.0;
    }

    BorderSide start(Border b) => isRtl ? b.right : b.left;
    BorderSide end(Border b) => isRtl ? b.left : b.right;

    // a side can only be removed if all adjacent cells render theirs
    var above = double.infinity;
    var below = double.infinity;
    for (var c = columnStart; c < columnStart + columnSpan; c++) {
      above = min(above, width(rowStart - 1, c, (b) => b.bottom));
      below = min(below, width(rowStart + rowSpan, c, (b) => b.top));
    }
    var before = double.infinity;
    var after = double.infinity;
    for (var r = rowStart; r < rowStart + rowSpan; r++) {
      before = min(before, width(r, columnStart - 1, end));
      after = min(after, width(r, columnStart + columnSpan, start));
    }

    final startSide =
        before >= start(border).width ? BorderSide.none : start(border);
    final endSide = after > end(border).width ? BorderSide.none : end(border);
    return Border(
      bottom: below > border.bottom.width ? BorderSide.none : border.bottom,
      left: isRtl ? endSide : startSide,
      right: isRtl ? startSide : endSide,
      top: above >= border.top.width ? BorderSide.none : border.top,
    );
  }
}

@immutable
class _TagTableDataCell {
  final Widget child;
  final int columnSpan;
  final BuildTree tree;
  final int rowSpan;

  const _TagTableDataCell(
    this.tree, {
    required this.child,
    required this.columnSpan,
    required this.rowSpan,
  });
}
