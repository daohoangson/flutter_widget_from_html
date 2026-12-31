import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:golden_toolkit/golden_toolkit.dart';
import 'package:logging/logging.dart';

import '_.dart' as helper;

Future<void> main() async {
  _loggerSetup();
  await loadAppFonts();

  group('basic usage', () {
    const html = '<table>'
        '<caption>Caption</caption>'
        '<tbody>'
        '<tr><th>Header 1</th><th>Header 2</th></tr>'
        '<tr><td>Value 1</td><td>Value 2</td></tr>'
        '</tbody>'
        '</table>';

    testWidgets('renders', (WidgetTester tester) async {
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children='
          '[HtmlTableCaption:child=[RichText:align=center,(:Caption)]],'
          '${_padding('[RichText:(+b:Header 1)]')},'
          '${_padding('[RichText:(+b:Header 2)]')},'
          '${_richtext('Value 1')},'
          '${_richtext('Value 2')}'
          ']]',
        ),
      );
    });
  });

  group('horizontal scroll view', () {
    final hw = HtmlWidget(
      '<table><tr><td>Foo</td></tr></table>',
      key: helper.hwKey,
    );

    testWidgets('renders in constrainted width', (WidgetTester tester) async {
      final explained = await explain(
        tester,
        null,
        hw: hw,
        useExplainer: false,
      );
      expect(explained, contains('SingleChildScrollView'));
    });

    testWidgets('skips in unconstrainted width', (WidgetTester tester) async {
      final explained = await explain(
        tester,
        null,
        hw: SingleChildScrollView(scrollDirection: Axis.horizontal, child: hw),
        useExplainer: false,
      );
      // because the entire `HtmlWidget` is already inside a scroll view
      // `HtmlTable` should not be put inside another one
      expect(explained, isNot(contains('SingleChildScrollView')));
    });
  });

  group('rtl', () {
    const html = '<table dir="rtl">'
        '<tbody><tr><td>Foo</td><td>Bar</td></tr></tbody>'
        '</table>';

    testWidgets('renders', (WidgetTester tester) async {
      final explained = await explain(tester, html);
      expect(explained, contains('[Align:alignment=centerRight,'));
      expect(explained, contains('[RichText:dir=rtl,(:Foo)]'));
      expect(explained, contains('[RichText:dir=rtl,(:Bar)]'));
    });
  });

  testWidgets('renders 2 tables', (WidgetTester tester) async {
    const html = '<table><tr><td>Foo</td></tr></table>'
        '<table><tr><td>Bar</td></tr></table>';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[Column:children='
        '[SingleChildScrollView:child=[HtmlTable:children=${_richtext('Foo')}]],'
        '[SingleChildScrollView:child=[HtmlTable:children=${_richtext('Bar')}]]'
        ']',
      ),
    );
  });

  testWidgets('renders THEAD/TBODY/TFOOT tags', (WidgetTester tester) async {
    const html = '''
<table>
  <tfoot><tr><td>Footer 1</td><td>Footer 2</td></tr></tfoot>
  <tbody><tr><td>Value 1</td><td>Value 2</td></tr></tbody>
  <thead><tr><th>Header 1</th><th>Header 2</th></tr></thead>
</table>''';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[SingleChildScrollView:child=[HtmlTable:children='
        '${_padding('[RichText:(+b:Header 1)]')},'
        '${_padding('[RichText:(+b:Header 2)]')},'
        '${_richtext('Value 1')},'
        '${_richtext('Value 2')},'
        '${_richtext('Footer 1')},'
        '${_richtext('Footer 2')}'
        ']]',
      ),
    );
  });

  group('inline style', () {
    testWidgets('renders cell stylings', (WidgetTester tester) async {
      const html = '<table>'
          '<tr><th>Header 1</th><th style="text-align: center">Header 2</th></tr>'
          '<tr><td>Value <em>1</em></td><td style="font-weight: bold">Value 2</td></tr>'
          '</table>';
      final explained = await explain(tester, html);
      expect(explained, contains('[RichText:align=center,(+b:Header 2)]'));
      expect(explained, contains('[RichText:(:Value (+i:1))]'));
      expect(explained, contains('[RichText:(+b:Value 2)]'));
    });

    testWidgets('renders row stylings', (WidgetTester tester) async {
      const html = '<table>'
          '<tr style="text-align: center"><th>Header 1</th><th>Header 2</th></tr>'
          '<tr style="font-weight: bold"><td>Value <em>1</em></td><td>Value 2</td></tr>'
          '</table>';
      final explained = await explain(tester, html);
      expect(explained, contains('[RichText:align=center,(+b:Header 1)]'));
      expect(explained, contains('[RichText:align=center,(+b:Header 2)]'));
      expect(explained, contains('[RichText:(+b:Value (+i+b:1))]'));
      expect(explained, contains('[RichText:(+b:Value 2)]'));
    });

    testWidgets('renders row stylings with single cell', (tester) async {
      const html = '<table><tr style="background-color: #f00">'
          '<td style="background-color: #0f0">Foo</td>'
          '</tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children='
          '[HtmlTableCell:child=[Container:color=#FF00FF00,child='
          '[Padding:(1,1,1,1),child='
          '[Align:alignment=centerLeft,widthFactor=1.0,child='
          '[CssBlock:child=[RichText:(:Foo)]]]]]]'
          ']]',
        ),
      );
    });

    testWidgets('renders section stylings', (WidgetTester tester) async {
      const html = '<table>'
          '<tbody style="text-align: right">'
          '<tr><th>Header 1</th><th style="text-align: center">Header 2</th></tr>'
          '<tr><td>Value <em>1</em></td><td style="font-weight: bold">Value 2</td></tr>'
          '</tbody>'
          '</table>';
      final explained = await explain(tester, html);
      expect(explained, contains('[RichText:align=right,(+b:Header 1)]'));
      expect(explained, contains('[RichText:align=center,(+b:Header 2)]'));
      expect(explained, contains('[RichText:align=right,(:Value (+i:1))]'));
      expect(explained, contains('[RichText:align=right,(+b:Value 2)]'));
    });
  });

  group('bgcolor', () {
    testWidgets('renders TABLE bgcolor', (WidgetTester tester) async {
      const html = '<table bgcolor="#f00"><tr><td>Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:color=#FFFF0000,child='
          '[SingleChildScrollView:child=[HtmlTable:children='
          '${_richtext('Foo')}'
          ']]]',
        ),
      );
    });

    testWidgets('renders TR bgcolor', (WidgetTester tester) async {
      const html = '<table><tr bgcolor="#f00">'
          '<td>Foo</td><td bgcolor="#0f0">Bar</td>'
          '</tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children='
          '${_background('#FFFF0000', '[RichText:(:Foo)]')},'
          '${_background('#FF00FF00', '[RichText:(:Bar)]')}'
          ']]',
        ),
      );
    });

    testWidgets('renders TD/TH bgcolor', (WidgetTester tester) async {
      const html = '<table><tr>'
          '<th bgcolor="#f00">Foo</th><td bgcolor="#0f0">Bar</td>'
          '</tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children='
          '${_background('#FFFF0000', '[RichText:(+b:Foo)]')},'
          '${_background('#FF00FF00', '[RichText:(:Bar)]')}'
          ']]',
        ),
      );
    });

    testWidgets('renders cell bgcolor over row style', (tester) async {
      const html = '<table><tr style="background-color: #f00">'
          '<td>Foo</td><td bgcolor="#0f0">Bar</td>'
          '</tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children='
          '${_background('#FFFF0000', '[RichText:(:Foo)]')},'
          '${_background('#FF00FF00', '[RichText:(:Bar)]')}'
          ']]',
        ),
      );
    });

    testWidgets('renders style over bgcolor', (WidgetTester tester) async {
      const html = '<table><tr><td bgcolor="#f00" '
          'style="background-color: #0f0">Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children='
          '${_background('#FF00FF00', '[RichText:(:Foo)]')}'
          ']]',
        ),
      );
    });

    testWidgets('skips TBODY bgcolor', (WidgetTester tester) async {
      const html = '<table><tbody bgcolor="#f00">'
          '<tr><td>Foo</td></tr>'
          '</tbody></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children='
          '${_richtext('Foo')}'
          ']]',
        ),
      );
    });

    testWidgets('skips DIV bgcolor', (WidgetTester tester) async {
      const html = '<div bgcolor="#f00">Foo</div>';
      final explained = await explain(tester, html);
      expect(explained, equals('[CssBlock:child=[RichText:(:Foo)]]'));
    });
  });

  group('border', () {
    testWidgets('renders border=0', (WidgetTester tester) async {
      const html =
          '<table border="0"><tbody><tr><td>Foo</td></tr></tbody></table>';
      await explain(tester, html);
      final table = tester.table;
      expect(table.border, isNull);
      expect(tester.table.borderSpacing, equals(2.0));
    });

    testWidgets('renders border=1', (WidgetTester tester) async {
      const html =
          '<table border="1"><tbody><tr><td>Foo</td></tr></tbody></table>';
      await explain(tester, html);
      final table = tester.table;
      expect(table.border, isNotNull);
      expect(tester.table.borderSpacing, equals(2.0));

      // default border color must match text color
      expect(table.border?.top.color, equals(const Color(0xFF001234)));
    });

    testWidgets('renders style', (WidgetTester tester) async {
      const html = '<table style="border: 1px solid black"><tbody>'
          '<tr><td>Foo</td></tr></tbody></table>';
      await explain(tester, html);
      final table = tester.table;
      expect(table.border, isNotNull);
      expect(tester.table.borderSpacing, equals(2.0));
    });
  });

  group('border-radius', () {
    testWidgets('renders TABLE border-radius', (WidgetTester tester) async {
      const html = '<table style="background: #f00; border-radius: 5px">'
          '<tr><td>Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:color=#FFFF0000,'
          'radius=[5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0],child='
          '[SingleChildScrollView:child=[HtmlTable:children='
          '${_richtext('Foo')}'
          ']]]',
        ),
      );
      expect(tester.table.borderRadius, equals(BorderRadius.circular(5)));
    });

    testWidgets('renders TD border-radius', (WidgetTester tester) async {
      const html = '<table><tr><td bgcolor="#f00" style="border-radius: 5px">'
          'Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children='
          '[HtmlTableCell:child=[Container:color=#FFFF0000,'
          'radius=[5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0],child='
          '[Padding:(1,1,1,1),child='
          '[Align:alignment=centerLeft,widthFactor=1.0,child=[CssBlock:child='
          '[RichText:(:Foo)]]]]]]'
          ']]',
        ),
      );
      expect(tester.cell.borderRadius, equals(BorderRadius.circular(5)));
    });

    testWidgets('renders TD border-radius inside border', (tester) async {
      const html = '<table><tr><td bgcolor="#f00" '
          'style="border: 2px solid; border-radius: 5px">Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        contains('[Container:color=#FFFF0000,'
            'radius=[3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0],child='),
      );
      expect(tester.cell.borderRadius, equals(BorderRadius.circular(5)));
    });

    testWidgets('skips TD border-radius with non-uniform border', (t) async {
      const html = '<table><tr><td bgcolor="#f00" '
          'style="border-top: 2px solid; border-radius: 5px">Foo</td></tr>'
          '</table>';
      final explained = await explain(t, html);
      expect(explained, isNot(contains('radius=')));
    });
  });

  group('cellpadding', () {
    testWidgets('renders without cellpadding', (WidgetTester tester) async {
      const html = '<table><tr><td>Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, contains('[Padding:(1,1,1,1),child='));
    });

    testWidgets('renders cellpadding=2', (WidgetTester tester) async {
      const html = '<table cellpadding="2"><tr><td>Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, isNot(contains('[Padding:(1,1,1,1),child=')));
      expect(explained, contains('[Padding:(2,2,2,2),child='));
    });

    group('inline style', () {
      testWidgets('renders table=1 cell=1', (WidgetTester tester) async {
        const html = '<table cellpadding="1">'
            '<tr><td style="padding: 1px">Foo</td></tr>'
            '</table>';
        final explained = await explain(tester, html);
        expect(explained, contains('[Padding:(1,1,1,1),child='));
      });

      testWidgets('renders table=1 cell=2', (WidgetTester tester) async {
        const html = '<table cellpadding="1">'
            '<tr><td style="padding: 2px">Foo</td></tr>'
            '</table>';
        final explained = await explain(tester, html);
        expect(explained, isNot(contains('[Padding:(1,1,1,1),child=')));
        expect(explained, contains('[Padding:(2,2,2,2),child='));
      });
    });
  });

  group('padding', () {
    testWidgets('renders padding inside border', (WidgetTester tester) async {
      const html = '<table style="border: 1px solid; padding: 10px">'
          '<tr><td>Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children='
          '${_richtext('Foo')}'
          ']]',
        ),
      );
      expect(tester.table.padding, equals(const EdgeInsets.all(10)));

      final tableTopLeft = tester.getTopLeft(find.byType(HtmlTable));
      final fooTopLeft = tester.getTopLeft(find.byType(RichText));
      // border + padding + border-spacing + cellpadding
      expect(fooTopLeft - tableTopLeft, equals(const Offset(14, 14)));
    });

    testWidgets('skips padding with border-collapse', (tester) async {
      const html = '<table style="border-collapse: collapse; padding: 10px">'
          '<tr><td>Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children='
          '${_richtext('Foo')}'
          ']]',
        ),
      );
      expect(tester.table.padding, equals(EdgeInsets.zero));
    });
  });

  group('cellspacing', () {
    testWidgets('renders without cellspacing', (WidgetTester tester) async {
      const html = '<table><tbody><tr><td>Foo</td></tr></tbody></table>';
      await explain(tester, html);
      expect(tester.table.borderSpacing, equals(2.0));
    });

    testWidgets('renders cellspacing=1', (WidgetTester tester) async {
      const html = '<table cellspacing="1"><tbody>'
          '<tr><td>Foo</td></tr>'
          '</tbody></table>';
      await explain(tester, html);
      expect(tester.table.borderSpacing, equals(1.0));
    });

    testWidgets('renders border-spacing', (WidgetTester tester) async {
      const html = '<table style="border-spacing: 1px"><tbody>'
          '<tr><td>Foo</td></tr>'
          '</tbody></table>';
      await explain(tester, html);
      expect(tester.table.borderSpacing, equals(1.0));
    });

    testWidgets('renders border-collapse without border', (tester) async {
      const html = '<table style="border-collapse: collapse"><tbody>'
          '<tr><td>Foo</td></tr>'
          '</tbody></table>';
      await explain(tester, html);
      final table = tester.table;
      expect(table.border, isNull);
      expect(table.borderCollapse, isTrue);
      expect(table.borderSpacing, equals(2.0));
    });

    testWidgets('renders border-collapse with border=1', (tester) async {
      const html = '<table border="1" style="border-collapse: collapse"><tbody>'
          '<tr><td>Foo</td></tr>'
          '</tbody></table>';
      await explain(tester, html);
      final table = tester.table;
      expect(table.border, isNotNull);
      expect(table.borderCollapse, isTrue);
      expect(table.borderSpacing, equals(2.0));
    });
  });

  group('border-collapse without table border', () {
    const all1 = 'border:1px solid black';
    const all3 = 'border:3px solid red';

    Future<void> render(
      WidgetTester tester,
      String rows, {
      String style = '',
    }) =>
        explain(
          tester,
          '<table cellpadding="0" style="border-collapse:collapse;$style">'
          '$rows</table>',
        );

    /// Returns the `top right bottom left` border widths of each cell.
    List<String> widths(WidgetTester tester) => tester
        .widgetList<HtmlTableCell>(find.byType(HtmlTableCell))
        .map((cell) => cell.border)
        .map((b) => [b?.top, b?.right, b?.bottom, b?.left])
        .map((sides) => sides.map((s) => s?.width.toInt() ?? 0).join(' '))
        .toList();

    List<Rect> rects(WidgetTester tester) {
      final table = tester.renderObject<RenderBox>(find.byType(HtmlTable));
      final rects = <Rect>[];
      table.visitChildren((child) {
        final offset = (child.parentData! as BoxParentData).offset;
        rects.add(offset & (child as RenderBox).size);
      });
      return rects;
    }

    testWidgets('renders one line between cells', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1">A</td><td style="$all1">B</td></tr>'
        '<tr><td style="$all1">C</td><td style="$all1">D</td></tr>',
      );
      expect(
        widths(tester),
        equals(['1 1 1 1', '1 1 1 0', '0 1 1 1', '0 1 1 0']),
      );
    });

    testWidgets('ignores border-spacing', (tester) async {
      await render(
        tester,
        '<tr><td>A</td><td>B</td></tr><tr><td>C</td><td>D</td></tr>',
        style: 'border-spacing:10px',
      );

      final cells = rects(tester);
      expect(cells[0].topLeft, equals(Offset.zero));
      expect(cells[1].left, equals(cells[0].right));
      expect(cells[2].top, equals(cells[0].bottom));
      expect(cells[3].bottomRight, equals(cells.last.bottomRight));
    });

    testWidgets('has the same size as a table with border', (tester) async {
      const rows = '<tr><td style="$all1">A</td><td style="$all1">B</td></tr>'
          '<tr><td style="$all1">C</td><td style="$all1">D</td></tr>';
      await render(tester, rows, style: all1);
      final expected = tester.getSize(find.byType(HtmlTable));

      await render(tester, rows);
      expect(tester.getSize(find.byType(HtmlTable)), equals(expected));
    });

    testWidgets('renders the wider border', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1">A</td><td style="$all3">B</td>'
        '<td style="$all1">C</td></tr>'
        '<tr><td style="$all3">D</td><td style="$all1">E</td><td>F</td></tr>',
      );
      expect(
        widths(tester),
        equals([
          '1 0 0 1',
          '3 3 3 3',
          '1 1 1 0',
          '3 3 3 3',
          '0 1 1 0',
          '0 0 0 0',
        ]),
      );
    });

    testWidgets('renders the first of equal borders', (tester) async {
      await render(
        tester,
        '<tr><td style="border:1px solid red">A</td>'
        '<td style="border:1px solid blue">B</td></tr>',
      );

      final cells = tester.widgetList<HtmlTableCell>(
        find.byType(HtmlTableCell),
      );
      expect(cells.first.border!.right.color, equals(const Color(0xFFFF0000)));
      expect(cells.last.border!.left, equals(BorderSide.none));
    });

    testWidgets('keeps contents apart next to a thick border', (tester) async {
      await render(
        tester,
        '<tr><td>A</td><td>B</td></tr>'
        '<tr><td style="$all3">C</td><td>D</td></tr>'
        '<tr><td>E</td><td>F</td></tr>',
      );

      final cells = rects(tester);
      expect(cells[1].left, equals(cells[0].right));
      expect(cells[2].top, equals(cells[0].bottom));
      expect(cells[4].top, equals(cells[2].bottom));
      expect(widths(tester)[2], equals('3 3 3 3'));
    });

    testWidgets('keeps borders without an adjacent one', (tester) async {
      const top = 'border-top:3px solid black';
      const bottom = 'border-bottom:3px solid black';
      await render(
        tester,
        '<tr><td style="$top">A</td></tr><tr><td style="$top">B</td></tr>'
        '<tr><td style="$top;$bottom">C</td></tr>',
      );
      expect(widths(tester), equals(['3 0 0 0', '3 0 0 0', '3 0 3 0']));
    });

    testWidgets('renders colspan', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1" colspan="2">A</td></tr>'
        '<tr><td style="$all1">B</td><td style="$all1">C</td></tr>'
        '<tr><td style="$all1" colspan="2">D</td></tr>',
      );
      expect(
        widths(tester),
        equals(['1 1 1 1', '0 1 1 1', '0 1 1 0', '0 1 1 1']),
      );
    });

    testWidgets('renders rowspan', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1" rowspan="2">A</td><td style="$all1">B</td></tr>'
        '<tr><td style="$all1">C</td></tr>',
      );
      expect(widths(tester), equals(['1 1 1 1', '1 1 1 0', '0 1 1 0']));
    });

    testWidgets('renders colspan over the column count', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1">A</td><td style="$all1">B</td></tr>'
        '<tr><td style="$all1" colspan="5">C</td></tr>',
      );
      expect(widths(tester), equals(['1 1 1 1', '1 1 1 0', '0 1 1 1']));
    });

    testWidgets('renders next to every row of rowspan', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1" rowspan="2">A</td><td style="$all3">B</td></tr>'
        '<tr><td>C</td></tr>'
        '<tr><td style="$all3">D</td><td>E</td></tr>',
      );
      expect(
        widths(tester),
        equals(['1 1 0 1', '3 3 3 3', '0 0 0 0', '3 3 3 3', '0 0 0 0']),
      );
    });

    testWidgets('keeps one-sided borders on their side', (tester) async {
      const rows = '<tr><td style="border-left:1px solid black">A</td>'
          '<td style="border-left:1px solid black">B</td></tr>';
      await render(tester, rows);
      expect(widths(tester), equals(['0 0 0 1', '0 0 0 1']));

      await render(tester, rows, style: 'direction:rtl');
      expect(widths(tester), equals(['0 0 0 1', '0 0 0 1']));
    });

    testWidgets('keeps all borders if separate', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1">A</td><td style="$all1">B</td></tr>',
        style: 'border-collapse:separate',
      );
      expect(widths(tester), equals(['1 1 1 1', '1 1 1 1']));
    });

    testWidgets('keeps a side with a borderless adjacent cell', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1">A</td><td>B</td></tr>'
        '<tr><td style="$all1" colspan="2">C</td></tr>',
      );
      expect(widths(tester), equals(['1 1 1 1', '0 0 0 0', '1 1 1 1']));
    });

    testWidgets('renders colspan over narrow columns', (tester) async {
      await render(
        tester,
        '<tr><td style="$all3" colspan="2">A</td></tr>'
        '<tr><td style="$all3;width:1px"></td>'
        '<td style="$all3;width:1px"></td></tr>',
        style: 'width:300px',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders rtl', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1">A</td><td style="$all1">B</td></tr>',
        style: 'direction:rtl',
      );
      expect(widths(tester), equals(['1 1 1 1', '1 0 1 1']));
      expect(rects(tester)[1].right, equals(rects(tester)[0].left));
    });

    testWidgets('fills the table width', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1;width:100px">A</td>'
        '<td style="$all1">B</td></tr>',
        style: 'width:300px',
      );
      expect(rects(tester).map((r) => r.width), equals([100, 200]));
    });

    testWidgets('renders caption', (tester) async {
      await render(
        tester,
        '<caption>A</caption><tr><td style="$all3">B</td></tr>',
      );
      expect(rects(tester)[0].top, equals(0));
      expect(rects(tester)[1].top, equals(rects(tester)[0].bottom));
      expect(widths(tester), equals(['3 3 3 3']));
    });

    testWidgets('keeps rounded borders', (tester) async {
      await render(
        tester,
        '<tr><td style="$all1;border-radius:5px">A</td>'
        '<td style="$all1;border-radius:5px">B</td></tr>',
      );
      expect(widths(tester), equals(['1 1 1 1', '1 1 1 1']));
    });
  });

  group('colspan / rowspan', () {
    testWidgets('renders colspan=1', (WidgetTester tester) async {
      const html =
          '<table><tbody><tr><td colspan="1">Foo</td></tr></tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);
      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 0)'));
    });

    testWidgets('renders colspan=2 as 1', (WidgetTester tester) async {
      const html =
          '<table><tbody><tr><td colspan="2">Foo</td></tr></tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);
      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 0)'));
    });

    testWidgets('renders colspan=2', (WidgetTester tester) async {
      const html = '<table><tbody>'
          '<tr><td>1</td><td>2</td></tr>'
          '<tr><td colspan="2">Foo</td></tr>'
          '</tbody></table>';
      final e = await explain(tester, html, useExplainer: false);
      expect(e, contains('(columnSpan: 2, columnStart: 0, rowStart: 1)'));
    });

    testWidgets('renders colspan=3 as 2', (WidgetTester tester) async {
      const html = '<table><tbody>'
          '<tr><td>1</td><td>2</td></tr>'
          '<tr><td colspan="3">Foo</td></tr>'
          '</tbody></table>';
      final e = await explain(tester, html, useExplainer: false);
      expect(e, contains('(columnSpan: 2, columnStart: 0, rowStart: 1)'));
    });

    testWidgets('renders rowspan=1', (WidgetTester tester) async {
      const html =
          '<table><tbody><tr><td rowspan="1">Foo</td></tr></tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);
      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 0)'));
    });

    testWidgets('renders rowspan=2 as 1', (WidgetTester tester) async {
      const html =
          '<table><tbody><tr><td rowspan="2">Foo</td></tr></tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);
      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 0)'));
    });

    testWidgets('renders rowspan=2', (WidgetTester tester) async {
      const html = '<table><tbody>'
          '<tr><td rowspan="2">Foo</td><td>1</td></tr>'
          '<tr><td>2</td></tr>'
          '</tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);
      expect(
        explained,
        contains('HtmlTableCell(columnStart: 0, rowSpan: 2, rowStart: 0)'),
      );
    });

    testWidgets('renders rowspan=3 as 2', (WidgetTester tester) async {
      const html = '<table><tbody>'
          '<tr><td rowspan="3">Foo</td><td>1</td></tr>'
          '<tr><td>2</td></tr>'
          '</tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);
      expect(
        explained,
        contains('HtmlTableCell(columnStart: 0, rowSpan: 2, rowStart: 0)'),
      );
    });

    testWidgets('renders rowspan=0', (t) async {
      const html = '<table><tbody>'
          '<tr><td rowspan="0">1.1</td><td>1.2</td></tr>'
          '<tr><td>2</td></tr>'
          '</tbody></table>';
      final explained = await explain(t, html, useExplainer: false);

      expect(explained, contains('(columnStart: 0, rowSpan: 2, rowStart: 0)'));
      expect(explained, contains('HtmlTableCell(columnStart: 1, rowStart: 0)'));
      expect(explained, contains('HtmlTableCell(columnStart: 1, rowStart: 1)'));
    });

    testWidgets('renders colspan=2 rowspan=2 as 1', (tester) async {
      const html =
          '<table><tbody><tr><td colspan="2" rowspan="2">Foo</td></tr></tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);
      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 0)'));
    });

    testWidgets('renders colspan=2 rowspan=2', (WidgetTester tester) async {
      const html = '<table><tbody>'
          '<tr><td colspan="2" rowspan="2">Foo</td><td>1</td></tr>'
          '<tr><td>2</td></td>'
          '<tr><td>3</td><td>4</td><td>5</td></td>'
          '</tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);
      expect(
        explained,
        contains(
          'HtmlTableCell(columnSpan: 2, columnStart: 0, '
          'rowSpan: 2, rowStart: 0)',
        ),
      );
    });

    testWidgets('renders cells being split by rowspan from above', (t) async {
      const html = '<table><tbody>'
          '<tr><td>1.1</td><td rowspan="2">1.2</td><td>1.3</td></tr>'
          '<tr><td>2.1</td><td>2.2</td></tr>'
          '</tbody></table>';
      final explained = await explain(t, html, useExplainer: false);

      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 0)'));
      expect(explained, contains('(columnStart: 1, rowSpan: 2, rowStart: 0)'));
      expect(explained, contains('HtmlTableCell(columnStart: 2, rowStart: 0)'));
      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 1)'));
      expect(explained, contains('HtmlTableCell(columnStart: 2, rowStart: 1)'));
    });
  });

  group('align', () {
    const windowSize = 100.0;
    const foo = '<tr><td>Foo</td></tr>';

    testWidgets('renders TABLE align=center', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<table>$foo</table><table align="center">$foo</table>';
      await explain(tester, html);

      final tables = find.byType(HtmlTable);
      final expected = tester.getSize(tables.first);
      final actual = tester.getRect(tables.last);
      expect(actual.width, equals(expected.width));
      expect(actual.left, equals(windowSize - actual.right));
    });

    testWidgets('renders TD align=center', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<table>$foo</table>'
          '<table><tr><td align="center">Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, contains('[RichText:align=center,(:Foo)]'));

      final tables = find.byType(HtmlTable);
      final expected = tester.getSize(tables.first);
      final actual = tester.getSize(tables.last);
      expect(actual.width, equals(expected.width));
    });

    testWidgets('renders TR align=center', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<table>$foo</table>'
          '<table><tr align="center"><td>Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, contains('[RichText:align=center,(:Foo)]'));

      final tables = find.byType(HtmlTable);
      final expected = tester.getSize(tables.first);
      final actual = tester.getSize(tables.last);
      expect(actual.width, equals(expected.width));
    });

    testWidgets('renders nested align=center', (WidgetTester tester) async {
      // the usual email button markup
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<table>$foo</table>'
          '<table style="width: 100%"><tr><td align="center">'
          '<table align="center"><tr><td align="center">Foo</td></tr></table>'
          '</td></tr></table>';
      await explain(tester, html);

      final tables = find.byType(HtmlTable);
      final expected = tester.getSize(tables.first);
      final actual = tester.getRect(tables.last);
      expect(actual.width, equals(expected.width));
      expect(actual.left, equals(windowSize - actual.right));
    });
  });

  group('width', () {
    const windowSize = 100.0;
    const foo = '<tr><td>Foo</td></tr>';

    testWidgets('renders TABLE width=100%', (WidgetTester tester) async {
      // https://github.com/daohoangson/flutter_widget_from_html/issues/971
      tester.setWindowSize(const Size(windowSize, windowSize));
      await explain(tester, '<table width="100%">$foo</table>');
      expect(tester.getSize(find.byType(HtmlTable)).width, equals(windowSize));
    });

    testWidgets('renders TABLE width=50', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      await explain(tester, '<table width="50">$foo</table>');
      expect(tester.getSize(find.byType(HtmlTable)).width, equals(50.0));
    });

    testWidgets('renders TD/TH width=50', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<table><tr><td style="width: 50px">Foo</td></tr></table>'
          '<table><tr><td width="50">Foo</td></tr></table>'
          '<table><tr><th width="50">Foo</th></tr></table>';
      await explain(tester, html);

      final tables = find.byType(HtmlTable);
      final expected = tester.getSize(tables.at(0)).width;
      expect(tester.getSize(tables.at(1)).width, equals(expected));
      expect(tester.getSize(tables.at(2)).width, equals(expected));
    });

    testWidgets('parses like browsers', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<table width="100%;direction:ltr">$foo</table>'
          '<table width=" 50.px">$foo</table>';
      await explain(tester, html);

      final tables = find.byType(HtmlTable);
      expect(tester.getSize(tables.at(0)).width, equals(windowSize));
      expect(tester.getSize(tables.at(1)).width, equals(50.0));
    });

    testWidgets('skips invalid values', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<table>$foo</table>'
          '<table width="0">$foo</table>'
          '<table width="auto">$foo</table>';
      await explain(tester, html);

      final tables = find.byType(HtmlTable);
      final expected = tester.getSize(tables.at(0)).width;
      expect(expected, lessThan(windowSize));
      expect(tester.getSize(tables.at(1)).width, equals(expected));
      expect(tester.getSize(tables.at(2)).width, equals(expected));
    });

    testWidgets('renders inline style over it', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<table width="100%" style="width: 50px">$foo</table>';
      await explain(tester, html);
      expect(tester.getSize(find.byType(HtmlTable)).width, equals(50.0));
    });

    testWidgets('renders TD align=center inside', (WidgetTester tester) async {
      // https://github.com/daohoangson/flutter_widget_from_html/issues/1070
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<table>$foo</table>'
          '<table width="100%;direction:ltr"><tr><td align="center">'
          '<table>$foo</table>'
          '</td></tr></table>';
      await explain(tester, html);

      final tables = find.byType(HtmlTable);
      final expected = tester.getSize(tables.first);
      final actual = tester.getRect(tables.last);
      expect(actual.width, equals(expected.width));
      expect(actual.left, equals(windowSize - actual.right));
    });

    group('TD width inside TABLE width=100%', () {
      const table = '<table width="100%" cellpadding="0" cellspacing="0">';
      const spacer = '<td width="20"></td>';

      Future<double> explainLeft(WidgetTester tester, String rows) async {
        tester.setWindowSize(const Size(windowSize, windowSize));
        await explain(tester, '$table$rows</table>');
        return tester.getTopLeft(find.byType(RichText).last).dx;
      }

      testWidgets('renders spacers', (WidgetTester tester) async {
        final left = await explainLeft(
          tester,
          '<tr>$spacer<td>Foo</td>$spacer</tr>',
        );
        expect(left, equals(20.0));
      });

      testWidgets('renders spacers with colspan', (WidgetTester tester) async {
        final left = await explainLeft(
          tester,
          '<tr><td colspan="3">Foo</td></tr>'
          '<tr>$spacer<td>Bar</td>$spacer</tr>',
        );
        expect(left, equals(20.0));
      });

      testWidgets('centers between empty cells', (WidgetTester tester) async {
        final left = await explainLeft(
          tester,
          '<tr style="width: 100%"><td></td><td width="42">Foo</td><td></td></tr>',
        );
        expect(left, equals(29.0));
      });

      testWidgets('renders percentage', (WidgetTester tester) async {
        final left = await explainLeft(
          tester,
          '<tr><td width="25%">Foo</td><td>Bar</td></tr>',
        );
        expect(left, equals(25.0));
      });

      testWidgets('renders max-width', (WidgetTester tester) async {
        final left = await explainLeft(
          tester,
          '<tr><td style="width: 60px; max-width: 20px">Foo</td>'
          '<td>Bar</td></tr>',
        );
        expect(left, equals(20.0));
      });

      testWidgets('scales widths of all columns', (WidgetTester tester) async {
        final left = await explainLeft(
          tester,
          '<tr><td width="20">Foo</td><td width="30">Bar</td></tr>',
        );
        expect(left, equals(40.0));
      });

      testWidgets('splits evenly without room left', (tester) async {
        final left = await explainLeft(
          tester,
          '<tr><td width="100">Foo</td><td>Bar</td></tr>',
        );
        expect(left, equals(50.0));
      });

      testWidgets('renders long word without overflow', (tester) async {
        final left = await explainLeft(
          tester,
          '<tr>$spacer<td>${'Foo' * 10}</td>$spacer</tr>',
        );
        expect(left, equals(20.0));
        final tableSize = tester.getSize(find.byType(HtmlTable));
        expect(tableSize.width, equals(windowSize));
      });
    });
  });

  group('table layout regressions', () {
    testWidgets('allows spacing to exceed the specified width', (tester) async {
      const html = '<table width="100" cellspacing="40">'
          '<tr><td>A</td><td>B</td></tr></table>';
      await explain(tester, html);

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(HtmlTable)).width, greaterThan(120));
    });

    testWidgets('keeps a label on one line in either row order',
        (tester) async {
      tester.setWindowSize(const Size(240, 240));
      const table = '<table width="100%" cellpadding="0" cellspacing="0">';
      const cells = '<tr><td width="110">A</td><td>B B</td><td>C</td></tr>';
      const span = '<tr><td colspan="2" width="160">Heading</td>'
          '<td width="80">C</td></tr>';

      for (final rows in ['$cells$span', '$span$cells']) {
        await explain(tester, '<p>B B</p>$table$rows</table>');
        final labels = helper.findText('B B');
        final cellLabel = find.descendant(
          of: find.byType(HtmlTable),
          matching: labels,
        );
        expect(labels, findsNWidgets(2));
        expect(cellLabel, findsOneWidget);
        final cellElement = cellLabel.evaluate().single;
        final standaloneLabel = find.byWidget(
          labels.evaluate().singleWhere((label) => label != cellElement).widget,
        );
        expect(
          tester.getSize(cellLabel).height,
          equals(tester.getSize(standaloneLabel).height),
        );
      }
    });

    testWidgets('leaves room for a sibling of a 100% cell', (tester) async {
      tester.setWindowSize(const Size(300, 300));
      const label = 'Labels';
      const html = '<table cellspacing="0"><tr><td width="100%">X</td>'
          '<td>$label</td></tr></table>';
      await explain(tester, html);

      final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(scrollable.position.maxScrollExtent, isZero);
      final paragraph = tester.renderObject<RenderParagraph>(
        helper.findText(label),
      );
      final boxes = paragraph.getBoxesForSelection(
        const TextSelection(baseOffset: 0, extentOffset: label.length),
      );
      final viewport = tester.getRect(find.byType(SingleChildScrollView));
      expect(boxes, isNotEmpty);
      for (final box in boxes) {
        final bounds = box.toRect().shift(paragraph.localToGlobal(Offset.zero));
        expect(viewport.intersect(bounds), equals(bounds));
      }
    });

    testWidgets('limits column width by the cell max-width', (tester) async {
      const html = '<table cellspacing="0" cellpadding="0"><tr>'
          '<td style="width:220px;max-width:20px">X</td>'
          '<td>Y</td></tr></table>';
      await explain(tester, html);

      final x = tester.getTopLeft(helper.findText('X')).dx;
      final y = tester.getTopLeft(helper.findText('Y')).dx;
      expect(y - x, equals(20));
    });

    testWidgets('lays out a flex cell after resizing the table',
        (tester) async {
      const html = '<table width="100%"><tr><td>'
          '<div style="display:flex"><span>Order</span><span>123</span></div>'
          '</td><td width="180">B</td></tr></table>';
      const child = HtmlWidget(html, textStyle: TextStyle(fontSize: 10));
      final flex = find.byType(HtmlFlex);
      final flexWidths = <double>[];

      for (final width in [200.0, 225.0]) {
        await tester.pumpWidget(MaterialApp(
          home: Center(child: SizedBox(width: width, child: child)),
        ));
        expect(tester.takeException(), isNull);
        for (final label in ['Order', '123']) {
          expect(
            find.descendant(
              of: flex,
              matching: find.textContaining(label, findRichText: true),
            ),
            findsOneWidget,
          );
        }
        flexWidths.add(tester.getSize(flex).width);
      }
      expect(flexWidths.last, greaterThan(flexWidths.first));
    });
  });

  group('valign', () {
    testWidgets('renders without align', (WidgetTester tester) async {
      const html = '<table><tr><td>Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, contains('[Align:alignment=centerLeft,'));
    });

    testWidgets('renders align=bottom', (WidgetTester tester) async {
      const html = '<table><tr><td valign="bottom">Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, isNot(contains('[Align:alignment=centerLeft,')));
      expect(explained, contains('[Align:alignment=bottomLeft,'));
    });

    testWidgets('renders align=middle', (WidgetTester tester) async {
      const html = '<table><tr><td valign="middle">Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, contains('[Align:alignment=centerLeft,'));
    });

    testWidgets('renders align=top', (WidgetTester tester) async {
      const html = '<table><tr><td valign="top">Foo</td></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, isNot(contains('[Align:alignment=centerLeft,')));
      expect(explained, contains('[Align:alignment=topLeft,'));
    });
  });

  group('combos', () {
    testWidgets('renders nested table', (WidgetTester tester) async {
      // https://github.com/daohoangson/flutter_widget_from_html/issues/1070
      const html = '<p>Foo bar bar</p>'
          '<table cellpadding="0"><tr><td>'
          '<table cellpadding="0"><tr>'
          '<td>Foo bar</td>'
          '<td></td>'
          '</tr></table>'
          '</td></tr></table>';
      await explain(tester, html);

      final fooBarBar = tester.getSize(helper.findText('Foo bar bar'));
      final fooBar = tester.getSize(helper.findText('Foo bar'));

      // previous version has a bug that makes text in nested table to break line
      // this test makes sure that bug is fixed
      expect(fooBar.height, equals(fooBarBar.height));
    });

    testWidgets('renders align=center', (WidgetTester tester) async {
      // https://github.com/daohoangson/flutter_widget_from_html/issues/1070
      const windowSize = 100.0;
      tester.setWindowSize(const Size(windowSize, windowSize));

      const html = '<table style="width: 100%"><tr><td align="center">'
          '<table><tr><td>Foo</td></tr></table>'
          '</td></tr></table>';
      await explain(tester, html);

      final foo = tester.getRect(find.byType(RichText));
      final width = foo.right - foo.left;
      final margin = (windowSize - width) / 2;
      expect(foo.left, equals(margin));
      expect(foo.right, equals(windowSize - margin));
    });

    testWidgets('renders HR tag', (WidgetTester tester) async {
      // https://github.com/daohoangson/flutter_widget_from_html/issues/1070
      const html = '<table><tr><td>Foo<hr /></td></tr></table>';
      await explain(tester, html);
      final foo = tester.getSize(find.byType(RichText));
      expect(foo.width, greaterThan(.0));

      final containerFinder = find.byType(Container);
      expect(
        containerFinder,
        findsNWidgets(2),
        reason: 'Implementation details: HR renders two `Container` widgets.',
      );
      final box = tester.firstRenderObject(containerFinder).renderBox;
      expect(box.size.width, equals(foo.width));
      expect(box.size.height, greaterThan(.0));
    });

    testWidgets('renders P tag inside justify', (WidgetTester tester) async {
      // https://github.com/daohoangson/flutter_widget_from_html/issues/1118
      const html =
          '<table style="text-align: justify;"><tr><td><p>Foo</p></td></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, contains('[RichText:align=justify,(:Foo)]'));
    });
  });

  group('error handling', () {
    testWidgets('missing header', (WidgetTester tester) async {
      const html = '<table><tbody>'
          '<tr><th>Header 1</th></tr>'
          '<tr><td>Value 1</td><td>Value 2</td></tr>'
          '</tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);

      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 0)'));
      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 1)'));
      expect(explained, contains('HtmlTableCell(columnStart: 1, rowStart: 1)'));
    });

    testWidgets('missing cell', (WidgetTester tester) async {
      const html = '<table><tbody>'
          '<tr><th>Header 1</th><th>Header 2</th></tr>'
          '<tr><td>Value 1</td></tr>'
          '</tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);

      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 0)'));
      expect(explained, contains('HtmlTableCell(columnStart: 1, rowStart: 0)'));
      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 1)'));
    });

    testWidgets('standalone CAPTION', (WidgetTester tester) async {
      const html = '<caption>Foo</caption>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('standalone TABLE', (WidgetTester tester) async {
      const html = '<table>Foo</table>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('TABLE display: none', (WidgetTester tester) async {
      const html =
          'Foo <table style="display: none"><tr><td>Bar</td></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('standalone TD', (WidgetTester tester) async {
      const html = '<td>Foo</td>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('standalone TH', (WidgetTester tester) async {
      const html = '<th>Foo</th>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('standalone TR', (WidgetTester tester) async {
      const html = '<tr>Foo</tr>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('TR display:none', (WidgetTester tester) async {
      const html = '<table><tr style="display: none"><td>Foo</td></tr>'
          '<tr><td>Bar</td></tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children=${_richtext('Bar')}]]',
        ),
      );
    });

    testWidgets('empty TD (#494)', (WidgetTester tester) async {
      const html =
          '<table><tbody><tr><td></td><td>Foo</td></tr></tbody></table>';
      final explained = await explain(tester, html, useExplainer: false);

      expect(explained, contains('HtmlTableCell(columnStart: 0, rowStart: 0)'));
      expect(explained, contains('HtmlTableCell(columnStart: 1, rowStart: 0)'));
    });

    testWidgets('TD display:none', (WidgetTester tester) async {
      const html = '<table><tr><td style="display: none">Foo</td>'
          '<td>Bar</td></tr></table>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[SingleChildScrollView:child=[HtmlTable:children=${_richtext('Bar')}]]',
        ),
      );
    });

    testWidgets('empty CAPTION', (WidgetTester tester) async {
      const html = '<table><caption></caption></table>';
      final explained = await explain(tester, html);
      expect(explained, equals('[widget0]'));
    });

    testWidgets('empty TR', (WidgetTester tester) async {
      const html = '<table><tr></tr></table>';
      final explained = await explain(tester, html);
      expect(explained, equals('[widget0]'));
    });

    testWidgets('empty TBODY', (WidgetTester tester) async {
      const html = '<table><tbody></tbody></table>';
      final explained = await explain(tester, html);
      expect(explained, equals('[widget0]'));
    });

    testWidgets('empty TABLE', (WidgetTester tester) async {
      const html = '<table></table>';
      final explained = await explain(tester, html);
      expect(explained, equals('[widget0]'));
    });
  });

  testWidgets('renders display: table', (WidgetTester tester) async {
    const html = '''
<div style="display: table">
  <div style="display: table-caption; text-align: center">Caption</div>
  <div style="display: table-row; font-weight: bold">
    <span style="display: table-cell">Header 1</span>
    <span style="display: table-cell">Header 2</span>
  </div>
  <div style="display: table-row">
    <span style="display: table-cell">Value 1</span>
    <span style="display: table-cell">Value 2</span>
  </div>
</div>''';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[SingleChildScrollView:child=[HtmlTable:children='
        '[HtmlTableCaption:child=[RichText:align=center,(:Caption)]],'
        '[HtmlTableCell:child=[CssBlock:child=[RichText:(+b:Header 1)]]],'
        '[HtmlTableCell:child=[CssBlock:child=[RichText:(+b:Header 2)]]],'
        '[HtmlTableCell:child=[CssBlock:child=[RichText:(:Value 1)]]],'
        '[HtmlTableCell:child=[CssBlock:child=[RichText:(:Value 2)]]]'
        ']]',
      ),
    );
  });

  testWidgets('renders display: table-cell without row', (tester) async {
    const html = '''
<div style="display: table">
  <div style="display: table-cell">Foo</div>
  <div style="display: table-cell">Bar</div>
</div>''';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[SingleChildScrollView:child=[HtmlTable:children='
        '[HtmlTableCell:child=[CssBlock:child=[RichText:(:Foo)]]],'
        '[HtmlTableCell:child=[CssBlock:child=[RichText:(:Bar)]]]'
        ']]',
      ),
    );
  });

  group('non-table display', () {
    Offset topLeft(WidgetTester tester, String text) =>
        tester.getTopLeft(helper.findText(text));

    for (final display in [
      'block',
      'flex',
      'inline',
      'inline-block',
      'table',
      'initial',
    ]) {
      for (final tag in ['td', 'th']) {
        testWidgets('renders $tag $display in its column', (tester) async {
          await explain(
            tester,
            '<table><tr><td>A</td><$tag style="display:$display">B</$tag>'
            '<td>C</td></tr><tr><td>D</td><td>E</td><td>F</td></tr></table>',
          );

          final b = topLeft(tester, 'B');
          expect(b.dx, equals(topLeft(tester, 'E').dx));
          expect(b.dy, equals(topLeft(tester, 'A').dy));
          expect(
            topLeft(tester, 'C').dx,
            equals(topLeft(tester, 'F').dx),
          );
        });
      }
    }

    testWidgets('stacks consecutive blocks in one column', (tester) async {
      await explain(
        tester,
        '<table><tr><td style="display:block">A</td>\n'
        '<td style="display:none">X</td>\n'
        '<td style="display:block">B</td><td>C</td></tr>'
        '<tr><td>D</td><td>E</td></tr></table>',
      );

      final a = topLeft(tester, 'A');
      final b = topLeft(tester, 'B');
      expect(helper.findText('X'), findsNothing);
      expect(b.dx, equals(a.dx));
      expect(b.dy, greaterThan(a.dy));
      expect(topLeft(tester, 'C').dx, equals(topLeft(tester, 'E').dx));
    });

    testWidgets('keeps consecutive inlines on one line', (tester) async {
      await explain(
        tester,
        '<table><tr><td style="display:inline">A</td>'
        '<td style="display:inline">B</td><td>C</td></tr>'
        '<tr><td>D</td><td>E</td></tr></table>',
      );

      final a = topLeft(tester, 'A');
      final b = topLeft(tester, 'B');
      expect(b.dx, greaterThan(a.dx));
      expect(b.dy, equals(a.dy));
      expect(topLeft(tester, 'C').dx, equals(topLeft(tester, 'E').dx));
    });

    testWidgets('starts a new column after a cell', (tester) async {
      await explain(
        tester,
        '<table><tr><td style="display:block">A</td><td>B</td>'
        '<td style="display:block">C</td></tr>'
        '<tr><td>D</td><td>E</td><td>F</td></tr></table>',
      );

      for (final pair in ['AD', 'BE', 'CF']) {
        expect(
          topLeft(tester, pair[0]).dx,
          equals(topLeft(tester, pair[1]).dx),
          reason: pair,
        );
      }
    });

    testWidgets('ignores colspan and rowspan', (tester) async {
      await explain(
        tester,
        '<table><tr><td colspan="2" rowspan="2" style="display:block">A</td>'
        '<td>B</td></tr><tr><td>C</td><td>D</td></tr></table>',
      );

      expect(topLeft(tester, 'A').dx, equals(topLeft(tester, 'C').dx));
      expect(topLeft(tester, 'B').dx, equals(topLeft(tester, 'D').dx));
    });

    testWidgets('renders next to rowspan', (tester) async {
      await explain(
        tester,
        '<table><tr><td rowspan="2">A</td><td>B</td><td>C</td></tr>'
        '<tr><td style="display:block">D</td><td>E</td></tr></table>',
      );

      expect(topLeft(tester, 'D').dx, equals(topLeft(tester, 'B').dx));
      expect(topLeft(tester, 'E').dx, equals(topLeft(tester, 'C').dx));
    });

    testWidgets('keeps the column of an empty block', (tester) async {
      await explain(
        tester,
        '<table><tr><td style="display:block"></td><td>A</td></tr>'
        '<tr><td>B</td><td>C</td></tr></table>',
      );

      expect(topLeft(tester, 'A').dx, equals(topLeft(tester, 'C').dx));
    });

    testWidgets('keeps the column of an empty inline', (tester) async {
      await explain(
        tester,
        '<table><tr><td style="display:inline;vertical-align:baseline"></td>'
        '<td>A</td></tr><tr><td>B</td><td>C</td></tr></table>',
      );

      expect(topLeft(tester, 'A').dx, equals(topLeft(tester, 'C').dx));
    });

    testWidgets('ignores invalid values', (tester) async {
      const html = '<table><tr><td rowspan="2" style="x">A</td>'
          '<td style="x">B</td><td colspan="2" style="x">C</td></tr>'
          '<tr><td>D</td><td>E</td><td>F</td></tr></table>';
      final expected = await explain(tester, html.replaceAll('x', ''));
      final actual =
          await explain(tester, html.replaceAll('x', 'display:invalid'));
      expect(actual, equals(expected));
    });

    for (final style in [
      'display:none;display:invalid',
      'display:NONE',
      'display:table-column',
    ]) {
      testWidgets('hides $style', (tester) async {
        await explain(
          tester,
          '<table><tr><td style="$style">A</td><td>B</td></tr>'
          '<tr style="$style"><td style="display:block">A</td></tr></table>',
        );
        expect(helper.findText('A'), findsNothing);
        expect(helper.findText('B'), findsOneWidget);
      });
    }

    testWidgets('renders row background and height once', (tester) async {
      for (final display in ['block', 'inline']) {
        final explained = await explain(
          tester,
          '<table><tr style="background:#f00;height:60px">'
          '<td style="display:$display">A</td>'
          '<td style="display:$display">B</td></tr>'
          '<tr><td>C</td></tr></table>',
        );

        const container = '[Container:color=#FFFF0000,child=';
        expect(container.allMatches(explained), hasLength(1));

        final cell = find.byType(HtmlTableCell).first;
        expect(tester.getSize(cell).height, equals(60));
        expect(
          tester.getSize(
            find.descendant(of: cell, matching: find.byType(Container)),
          ),
          equals(tester.getSize(cell)),
        );
      }
    });

    testWidgets('grows over row height', (tester) async {
      await explain(
        tester,
        '<table><tr style="height:20px"><td style="display:block">A</td>'
        '<td style="display:block">B</td></tr><tr><td>C</td></tr></table>',
      );
      expect(
        topLeft(tester, 'C').dy,
        greaterThan(tester.getBottomLeft(helper.findText('B')).dy),
      );
    });

    testWidgets('renders row border once', (tester) async {
      final explained = await explain(
        tester,
        '<table><tr style="border:3px solid #f00">'
        '<td style="display:block">A</td></tr></table>',
      );
      expect(explained, isNot(contains('[Container:border=')));

      final cell = tester.widget<HtmlTableCell>(find.byType(HtmlTableCell));
      expect(cell.border!.top.width, equals(3));
    });

    testWidgets('inherits row text styles', (tester) async {
      final explained = await explain(
        tester,
        '<table><tr style="color:#f00;text-align:right">'
        '<td style="display:block">A</td></tr></table>',
      );
      expect(explained, contains('align=right,(#FFFF0000:A)'));
    });

    testWidgets('renders block at the top', (tester) async {
      await explain(
        tester,
        '<table><tr><td style="display:block;vertical-align:middle">A</td>'
        '<td>B<br>C<br>D</td></tr></table>',
      );
      final cell = find.byType(HtmlTableCell).first;
      expect(
        topLeft(tester, 'A').dy,
        lessThan(tester.getCenter(cell).dy - 10),
      );
    });

    testWidgets('renders border attribute', (tester) async {
      const td = '<td style="display:block">A</td>';
      const inner = '<table><tr>$td</tr></table>';
      const border = 'border=1.0@solid#FF001234';

      final outer = await explain(
        tester,
        '<table border="1"><tr>$td<td style="display:block">$inner</td>'
        '</tr></table>',
      );
      expect('[Container:$border'.allMatches(outer), hasLength(2));

      final both = await explain(
        tester,
        '<table border="1"><tr><td style="display:block">'
        '${inner.replaceFirst('<table>', '<table border="1">')}'
        '</td></tr></table>',
      );
      expect('[Container:$border'.allMatches(both), hasLength(2));
    });

    testWidgets('renders nested table', (tester) async {
      await explain(
        tester,
        '<table><tr><td>A</td><td style="display:block">'
        '<table><tr><td>B</td><td style="display:block">C</td></tr></table>'
        '</td></tr></table>',
      );

      expect(topLeft(tester, 'C').dy, equals(topLeft(tester, 'B').dy));
      expect(
        topLeft(tester, 'C').dx,
        greaterThan(topLeft(tester, 'B').dx),
      );
    });

    const rows = '<tr><td>A</td><td>B</td></tr><tr><td>C</td><td>D</td></tr>';
    final tables = {
      'TR': rows.replaceFirst('<tr>', '<tr style="display:block">'),
      'TR flex': rows.replaceAll('<tr>', '<tr style="display:flex">'),
      'THEAD': '<thead style="display:block">$rows</thead>',
      'TBODY': '<tbody style="display:block">$rows</tbody>',
      'TFOOT': '<tfoot style="display:block">$rows</tfoot>',
      'TR table-cell':
          rows.replaceAll('<tr>', '<tr style="display:table-cell">'),
      'TBODY table-row': '<tbody style="display:table-row">$rows</tbody>',
      'TR none then table-row': rows.replaceAll(
        '<tr>',
        '<tr style="display:none;display:table-row">',
      ),
    };
    for (final entry in tables.entries) {
      testWidgets('renders ${entry.key} as usual', (tester) async {
        final expected =
            await explain(tester, '<table><tbody>$rows</tbody></table>');
        final actual = await explain(tester, '<table>${entry.value}</table>');
        expect(actual, equals(expected));
      });
    }

    testWidgets('renders TBODY table-header-group first', (tester) async {
      await explain(
        tester,
        '<table><tbody><tr><td>A</td></tr></tbody>'
        '<tbody style="display:table-header-group"><tr><td>B</td></tr></tbody>'
        '</table>',
      );
      expect(topLeft(tester, 'B').dy, lessThan(topLeft(tester, 'A').dy));
    });

    for (final display in ['block', 'table-row', 'table-row-group']) {
      testWidgets('renders CAPTION $display', (tester) async {
        await explain(
          tester,
          '<table><caption style="display:$display">A</caption>'
          '<tr><td>B</td></tr></table>',
        );

        expect(find.byType(HtmlTableCaption), findsOneWidget);
        expect(topLeft(tester, 'A').dy, lessThan(topLeft(tester, 'B').dy));
      });
    }

    testWidgets('hides TR via customStylesBuilder', (tester) async {
      await explain(
        tester,
        null,
        hw: HtmlWidget(
          '<table><tr class="x"><td>A</td><td style="display:block">A</td></tr>'
          '<tr><td>B</td></tr></table>',
          customStylesBuilder: (e) =>
              e.classes.contains('x') ? {'display': 'none'} : null,
          key: helper.hwKey,
        ),
      );
      expect(helper.findText('A'), findsNothing);
      expect(helper.findText('B'), findsOneWidget);
    });
  });

  group('HtmlTable', () {
    group('_TableRenderObject setters', () {
      testWidgets('updates border', (WidgetTester tester) async {
        await explain(tester, '<table border="1"><tr><td>1</td></tr></table>');
        final before = tester.table;
        expect(before.border!.bottom.width, equals(1.0));

        await explain(tester, '<table border="2"><tr><td>2</td></tr></table>');
        final after = tester.table;
        expect(after.border!.bottom.width, equals(2.0));
      });

      testWidgets('updates borderCollapse', (WidgetTester tester) async {
        await explain(
          tester,
          '<table style="border-collapse: separate"><tr><td>1</td></tr></table>',
        );
        final before = tester.table;
        expect(before.borderCollapse, isFalse);

        await explain(
          tester,
          '<table style="border-collapse: collapse"><tr><td>2</td></tr></table>',
        );
        final after = tester.table;
        expect(after.borderCollapse, isTrue);
      });

      testWidgets('updates borderSpacing', (WidgetTester t) async {
        await explain(t, '<table cellspacing="10"><tr><td>1</td></tr></table>');
        final before = t.table;
        expect(before.borderSpacing, equals(10.0));

        await explain(t, '<table cellspacing="20"><tr><td>2</td></tr></table>');
        final after = t.table;
        expect(after.borderSpacing, equals(20.0));
      });

      testWidgets('updates padding', (WidgetTester tester) async {
        await explain(
          tester,
          '<table style="padding: 10px"><tr><td>1</td></tr></table>',
        );
        final before = tester.table;
        expect(before.padding, equals(const EdgeInsets.all(10)));

        await explain(
          tester,
          '<table style="padding: 20px"><tr><td>2</td></tr></table>',
        );
        final after = tester.table;
        expect(after.padding, equals(const EdgeInsets.all(20)));
      });

      testWidgets('updates textDirection', (WidgetTester tester) async {
        await explain(tester, '<table><tr><td>Foo</td></tr></table>');
        final before = tester.table;
        expect(before.textDirection, equals(TextDirection.ltr));

        await explain(tester, '<table dir="rtl"><tr><td>Foo</td></tr></table>');
        final after = tester.table;
        expect(after.textDirection, equals(TextDirection.rtl));
      });
    });

    testWidgets('computeDistanceToActualBaseline', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                HtmlTable(
                  children: [
                    HtmlTableCell(
                      columnStart: 0,
                      rowStart: 0,
                      child: Text('Foo'),
                    ),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.all(10),
                  child: Text('Bar'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('computeDistanceToActualBaseline with 2 cells', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                HtmlTable(
                  children: [
                    HtmlTableCell(
                      columnStart: 0,
                      rowStart: 0,
                      child: Text('One'),
                    ),
                    HtmlTableCell(
                      columnStart: 1,
                      rowStart: 0,
                      child: Text('Two'),
                    ),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.all(10),
                  child: Text('Foo'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('computeDistanceToActualBaseline without cell', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                HtmlTable(
                  children: [],
                ),
                Padding(
                  padding: EdgeInsets.all(10),
                  child: Text('Foo'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('computeDryLayout', (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        HtmlTable(
          key: key,
          children: const [
            HtmlTableCell(
              columnStart: 0,
              rowStart: 0,
              child: SizedBox(width: 100, height: 50),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        key.renderBox.getDryLayout(
          const BoxConstraints(
            maxHeight: 100,
            maxWidth: 100,
          ),
        ),
        equals(const Size(100, 50)),
      );
    });

    testWidgets('computeDryLayout without cell', (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        HtmlTable(
          key: key,
          children: const [],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        key.renderBox.getDryLayout(const BoxConstraints()),
        equals(Size.zero),
      );
    });

    testWidgets('computeDryBaseline', (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: HtmlTable(
            key: key,
            children: const [
              HtmlTableCell(
                columnStart: 0,
                rowStart: 0,
                child: Text('Cell'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      final renderBox = key.renderBox;
      final baseline = renderBox.getDryBaseline(
        const BoxConstraints(maxWidth: 100, maxHeight: 100),
        TextBaseline.alphabetic,
      );
      expect(baseline, isNotNull);
    });

    testWidgets('performs hit test', (tester) async {
      const href = 'href';
      final urls = <String>[];

      await tester.pumpWidget(
        helper.HitTestApp(
          html: '<table><tr><td><a href="$href">Tap me</a></td></tr></table>',
          list: urls,
        ),
      );
      expect(await helper.tapText(tester, 'Tap me'), equals(1));

      await tester.pumpAndSettle();
      expect(urls, equals(const [href]));
    });

    group('getMinIntrinsicWidth', () {
      final left = GlobalKey(debugLabel: 'left');
      final right = GlobalKey(debugLabel: 'right');
      final table = GlobalKey(debugLabel: 'table');

      Future<void> pumpColumn(WidgetTester tester, List<Widget> children) {
        tester.setWindowSize(const Size(100, 200));

        return tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ),
        );
      }

      testWidgets("uses cell's natural width by default", (tester) async {
        final natural = GlobalKey(debugLabel: 'natural');

        await pumpColumn(tester, [
          Text('Foo foo', key: natural),
          HtmlTable(
            key: table,
            children: [
              HtmlTableCell(
                columnStart: 0,
                rowStart: 0,
                child: Text('Foo foo', key: left),
              ),
              HtmlTableCell(
                columnStart: 1,
                rowStart: 0,
                child: Text('Foo foo', key: right),
              ),
            ],
          ),
        ]);

        expect(left.width, equals(natural.width));
        expect(right.width, equals(natural.width));
        expect(left.width + right.width, lessThanOrEqualTo(table.width));
      });

      testWidgets("uses cell's min width if too crowded", (tester) async {
        final min = GlobalKey(debugLabel: 'min');

        await pumpColumn(tester, [
          Text('Foo', key: min),
          HtmlTable(
            key: table,
            children: [
              HtmlTableCell(
                columnStart: 0,
                rowStart: 0,
                child: Text('Foo foo foo foo', key: left),
              ),
              const HtmlTableCell(
                columnStart: 1,
                rowStart: 0,
                child: Text('super' 'wide' 'without' 'space'),
              ),
            ],
          ),
        ]);

        expect(left.width, equals(min.width));
      });

      testWidgets("uses fair width if crowded but couldn't measure", (t) async {
        await pumpColumn(t, [
          HtmlTable(
            key: table,
            children: [
              HtmlTableCell(
                columnStart: 0,
                rowStart: 0,
                child: LayoutBuilder(
                  builder: (_, __) => const Text('Foo foo foo foo'),
                  key: left,
                ),
              ),
              const HtmlTableCell(
                columnStart: 1,
                rowStart: 0,
                child: Text('super' 'wide' 'without' 'space'),
              ),
            ],
          ),
        ]);

        expect(left.width, equals(table.width / 2));
      });

      testWidgets("skips narrow cell in the same column", (tester) async {
        _loggerMessages.clear();
        final first = GlobalKey(debugLabel: 'first');
        final second = GlobalKey(debugLabel: 'second');

        await pumpColumn(tester, [
          HtmlTable(
            key: table,
            children: [
              HtmlTableCell(
                columnStart: 0,
                rowStart: 0,
                child: Text('Foofoofoofoo', key: first),
              ),
              const HtmlTableCell(
                columnStart: 1,
                rowStart: 0,
                child: Text('super' 'wide' 'without' 'space'),
              ),
              HtmlTableCell(
                columnStart: 0,
                rowStart: 1,
                child: Text('Foo', key: second),
              ),
              const HtmlTableCell(
                columnStart: 1,
                rowStart: 1,
                child: Text('Bar'),
              ),
            ],
          ),
        ]);

        expect(second.width, equals(first.width));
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
          'screenshot testing',
          () {
            setUp(() => WidgetFactory.debugDeterministicLoadingWidget = true);
            tearDown(
              () => WidgetFactory.debugDeterministicLoadingWidget = false,
            );

            final multiline =
                'Lorem ipsum dolor sit amet, consectetur adipiscing elit.<br />\n' *
                    3;
            const tableWithImage =
                '<table border="1"><tr><td><img src="asset:test/images/logo.png" width="50" height="50" /></td></tr></table>';
            final testCases = <String, String>{
              'align_center_shrink_wrap': '''
<p>Content-sized centered table</p>
<table align="center" border="1" bgcolor="#dceeff" cellpadding="8">
  <tr><td align="center">Centered</td></tr>
</table>
<p>Centered table in RTL</p>
<div dir="rtl">
  <table align="center" border="1" bgcolor="#dceeff" cellpadding="8">
    <tr><td align="center">Centered</td></tr>
  </table>
</div>''',
              'align_center_nested_email_button': '''
<table width="100%" bgcolor="#eeeeee">
  <tr><td align="center" style="padding: 16px">
    <table align="center" bgcolor="#1565c0">
      <tr><td align="center" style="color: white; padding: 12px">Read more</td></tr>
    </table>
  </td></tr>
</table>''',
              'width_attribute_table': '''
<p>Percentage width</p>
<table width="50%" border="1" bgcolor="#dceeff">
  <tr><td>50%</td></tr>
</table>
<p>Pixel width</p>
<table width="240" border="1" bgcolor="#dceeff">
  <tr><td>240px</td></tr>
</table>
<p>Inline CSS overrides the attribute</p>
<table width="100%" style="width: 160px" border="1" bgcolor="#dceeff">
  <tr><td>160px</td></tr>
</table>''',
              'width_attribute_cells': '''
<table border="1" cellspacing="0" cellpadding="8">
  <tr>
    <th width="160" bgcolor="#dceeff">160px header</th>
    <th width="240" bgcolor="#dceeff">240px header</th>
  </tr>
  <tr><td>First</td><td>Second</td></tr>
</table>
<p>Widths specified on TD</p>
<table border="1" cellspacing="0" cellpadding="8">
  <tr>
    <td width="160" bgcolor="#dceeff">160px cell</td>
    <td width="240" bgcolor="#dceeff">240px cell</td>
  </tr>
</table>''',
              'aspect_ratio_img': '''
<div>$tableWithImage</div><br />

<div style="width: 25px">$tableWithImage</div><br />

<div style="height: 25px">$tableWithImage</div>''',
              'collapsed_border': '''
<table border="1" style="border-collapse: collapse">
  <tr>
    <td>Foo</td>
    <td style="border: 1px solid red">Foo</td>
    <td style="border: 5px solid green">Bar</td>
  </tr>
</table>''',
              'colspan': '''
<table border="1">
  <tr><td colspan="2">Lorem ipsum dolor sit amet.</td></tr>
  <tr><td>Foo</td><td>Bar</td></tr>
</table>''',
              'rowspan': '''
<table border="1">
  <tr><td rowspan="2">$multiline</td><td>Foo</td></tr>
  <tr><td>Bar</td></tr>
</table>''',
              // TODO: doesn't match browser output
              'sizing_height_1px': '''
Above

<table border="1" style="height: 1px">
  <tr>
    <td style="height: 1px">Foo</td>
  </tr>
</table>

Below''',
              'sizing_width_100_percent': '''
<table border="1" style="width: 100%">
  <tr>
    <td>One</td>
    <td>Two</td>
    <td>Three</td>
  </tr>
</table>''',
              'valign_baseline_1a': '''
<table border="1">
  <tr>
    <td valign="baseline">$multiline</td>
    <td valign="baseline"><div style="margin: 10px">Foo</div></td>
  </tr>
</table>''',
              'valign_baseline_1b': '''
<table border="1">
  <tr>
    <td valign="baseline">Foo</td>
    <td valign="baseline"><div style="margin: 10px">10px</div></td>
    <td valign="baseline"><div style="margin: 30px">30px</div></td>
    <td valign="baseline"><div style="margin: 20px">20px</div></td>
  </tr>
</table>''',
              'valign_baseline_1c': '''
<table border="1">
  <tr>
    <td valign="baseline"><div style="margin: 10px">10px</div></td>
    <td valign="baseline">Foo</td>
    <td valign="baseline"><div style="margin: 30px">30px</div></td>
    <td valign="baseline"><div style="margin: 20px">20px</div></td>
  </tr>
</table>''',
              'valign_baseline_2': '''
<table border="1">
  <tr>
    <td valign="baseline"><div style="padding: 10px">Foo</div></td>
    <td valign="baseline">$multiline</td>
  </tr>
</table>''',
              'valign_baseline_3': '''
<table border="1">
  <tr>
    <td valign="baseline"><div style="padding: 10px">$multiline</div></td>
    <td valign="baseline">Foo</td>
  </tr>
</table>''',
              // https://github.com/daohoangson/flutter_widget_from_html/issues/171
              // https://github.com/daohoangson/flutter_widget_from_html/issues/1028
              'row_color': '''
<table style="border-collapse: collapse;">
  <tr>
    <th>First Name</th>
    <th>Last Name</th>
    <th>Points</th>
  </tr>
  <tr style="background-color: #f2f2f2;">
    <td>Jill</td>
    <td>Smith</td>
    <td>50</td>
  </tr>
  <tr>
    <td>Eve</td>
    <td>Jackson</td>
    <td>94</td>
  </tr>
  <tr style="background-color: #f2f2f2;">
    <td>Adam</td>
    <td>Johnson</td>
    <td style="background-color: red;">67</td>
  </tr>
</table>''',
              'rtl': '''
<table dir="rtl">
  <tr>
    <td>Foo Foo Foo</td>
    <td>Bar</td>
  </tr>
  <tr>
    <td>Foo</td>
    <td>Bar Bar Bar</td>
  </tr>
</table>
''',
              // TODO: doesn't match browser output
              // `LayoutBuilder` prevents baseline alignment from working properly since #1073
              'table_in_list': '''
<ul>
  <li>
    <table border="1"><tr><td>Foo</td></tr></table>
  </li>
</ul>''',
              // TODO: doesn't match browser output
              // `LayoutBuilder` prevents baseline alignment from working properly since #1073
              'table_with_2_cells_in_list': '''
<ul>
  <li>
    <table border="1">
      <tr>
        <td><div style="margin: 5px">Foo</div></td>
        <td>Bar<br />Bar</td>
      </tr>
    </table>
  </li>
</ul>''',
              'table_in_table': '''
<table border="1">
  <tr>
    <td style="background: red">
      <table border="1">
        <tr><td style="background: green">Foo</td></tr>
      </table>
    </td>
    <td>$multiline</td>
  </tr>
</table>''',
              // https://github.com/daohoangson/flutter_widget_from_html/issues/1322
              // https://github.com/daohoangson/flutter_widget_from_html/issues/1446
              'text_align_center': '''
<table border="1">
  <tr>
    <td>Long long long text</td>
  </tr>
  <tr>
    <td style="text-align: center;">Short text</td>
  </tr>
</table>
''',
              'width_redistribution_wide': '''
<div style="background: red; width: 400px">
  <table border="1">
    <tr>
      <td>Foo</td>
      <td>Lorem ipsum dolor sit amet.</td>
      <td>Foo bar</td>
    </tr>
  </table>
</div>''',
              'width_redistribution_wide2': '''
<div style="background: red; width: 200px">
  <table border="1">
    <tr>
      <td>Foo</td>
      <td>Lorem ipsum dolor sit amet.</td>
      <td>Foo bar</td>
    </tr>
  </table>
</div>''',
              // TODO: doesn't match browser output
              'width_in_percent': '''
<table border="1">
  <tr>
    <td style="background: red; width: 30%">Foo</td>
    <td style="background: green; width: 70%">Bar</td>
  </tr>
</table>''',
              'width_in_percent_100_nested': '''
<table border="1">
  <tr>
    <td>
      <table border="1">
        <tr>
          <td style="width: 100%">Foo</td>
        </tr>
      </table>
    </td>
  </tr>
</table>''',
              'width_in_px': '''
<table border="1">
  <tr>
    <td style="width: 50px">Foo</td>
    <td style="width: 100px">Bar</td>
  </tr>
</table>''',
            };

            for (final testCase in testCases.entries) {
              testGoldens(
                testCase.key,
                (tester) async {
                  await tester.pumpWidgetBuilder(
                    _Golden(testCase.value.trim()),
                    wrapper: materialAppWrapper(theme: ThemeData.light()),
                    surfaceSize: const Size(600, 400),
                  );

                  await screenMatchesGolden(tester, testCase.key);
                },
                skip: goldenSkip != null,
              );
            }

            testGoldens(
              'horizontal_scroll_view',
              (tester) async {
                await tester.pumpWidgetBuilder(
                  const _Golden('''
<table border="1">
  <tr>
    <td>Foofoofoofoofoofoofoofoofoofoo</td>
    <td>Bar</td>
  </tr>
</table>
'''),
                  wrapper: materialAppWrapper(theme: ThemeData.light()),
                  surfaceSize: const Size(100, 100),
                );

                await screenMatchesGolden(tester, 'horizontal_scroll_view/foo');

                final bar = helper.findText('Bar').evaluate().single;
                await Scrollable.ensureVisible(bar);
                await screenMatchesGolden(tester, 'horizontal_scroll_view/bar');
              },
              skip: goldenSkip != null,
            );
          },
          skip: goldenSkip,
        );
      },
      config: GoldenToolkitConfiguration(
        fileNameFactory: (n) => '${helper.kGoldenFilePrefix}/table/$n.png',
      ),
    );
  });

  group('HtmlTableCell', () {
    group('debugTypicalAncestorWidgetClass', () {
      testWidgets('throws error if parent is not HtmlTable', (tester) async {
        await tester.pumpWidget(
          const HtmlTableCell(columnStart: 0, rowStart: 0, child: widget0),
        );
        expect(
          tester.takeException(),
          isAssertionError.having(
            (error) => error.message,
            'message',
            contains(
              'Typically, HtmlTableCell widgets are placed directly inside HtmlTable widgets.',
            ),
          ),
        );
      });
    });
  });

  group('ValignBaseline', () {
    testWidgets('_ValignBaselineRenderObject updates index', (tester) async {
      await explain(
        tester,
        '<table style="border-collapse: separate">'
        '<tr><td>Foo</td>'
        '<td valign="baseline">Bar</td></tr>'
        '</table>',
        useExplainer: false,
      );
      final finder = find.byType(ValignBaseline);
      final before = tester.firstRenderObject(finder);
      expect(before.toStringShort(), endsWith('(index: 0)'));

      await explain(
        tester,
        '<table style="border-collapse: separate">'
        '<tr><td>Foo</td></tr>'
        '<tr><td valign="baseline">Bar</td></tr>'
        '</table>',
        useExplainer: false,
      );
      final after = tester.firstRenderObject(finder);
      expect(after.toStringShort(), endsWith('(index: 1)'));
    });

    testWidgets("renders first text by second's baseline", (tester) async {
      final foo = GlobalKey();
      final bar = GlobalKey();
      const padding = EdgeInsets.all(12);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValignBaselineContainer(
              child: Row(
                children: [
                  ValignBaseline(
                    index: 0,
                    child: Text('Foo', key: foo),
                  ),
                  ValignBaseline(
                    index: 0,
                    child: Padding(
                      padding: padding,
                      child: Text('Bar', key: bar),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fooTop = foo.renderBox.top;
      final barTop = bar.renderBox.top;
      expect(fooTop, equals(padding.top));
      expect(barTop, equals(fooTop));
    });

    testWidgets("renders second text by first's baseline", (tester) async {
      final foo = GlobalKey();
      final bar = GlobalKey();
      const padding = EdgeInsets.all(21);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValignBaselineContainer(
              child: Row(
                children: [
                  ValignBaseline(
                    index: 0,
                    child: Padding(
                      padding: padding,
                      child: Text('Foo', key: foo),
                    ),
                  ),
                  ValignBaseline(
                    index: 0,
                    child: Text('Bar', key: bar),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fooTop = foo.renderBox.top;
      final barTop = bar.renderBox.top;
      expect(fooTop, equals(padding.top));
      expect(barTop, equals(fooTop));
    });

    testWidgets('renders without container', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ValignBaseline(
              index: 0,
              child: Text('Foo'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Foo'), findsOneWidget);
    });
  });
}

Future<String> explain(
  WidgetTester tester,
  String? html, {
  Widget? hw,
  bool useExplainer = true,
}) {
  _loggerMessages.clear();
  return helper.explain(tester, html, hw: hw, useExplainer: useExplainer);
}

String _background(String color, String child) => '[HtmlTableCell:child='
    '[Container:color=$color,child='
    '[Padding:(1,1,1,1),child='
    '[Align:alignment=centerLeft,widthFactor=1.0,child=[CssBlock:child='
    '$child]]]]]';

String _padding(String child) => '[HtmlTableCell:child='
    '[Padding:(1,1,1,1),child='
    '[Align:alignment=centerLeft,widthFactor=1.0,child=[CssBlock:child='
    '$child]]]]';

final _loggerIsGitHubAction = Platform.environment['GITHUB_ACTIONS'] == 'true';
final _loggerMessages = [];

void _loggerSetup() {
  Logger.root.level = Level.FINER;
  Logger.root.onRecord.listen((LogRecord record) {
    _loggerMessages.add(record.message);
    if (_loggerIsGitHubAction) {
      // skip printing if we are in GitHub Actions, it's too noisy
      return;
    }

    final prefix = '${record.time.toIso8601String().substring(11)} '
        '${record.loggerName}@${record.level.name} ';
    debugPrint('$prefix${record.message}');

    final error = record.error;
    if (error != null) {
      debugPrint('$prefix$error');
    }
  });
}

String _richtext(String text) => _padding('[RichText:(:$text)]');

extension on WidgetTester {
  HtmlTableCell get cell => widget(find.byType(HtmlTableCell));

  HtmlTable get table => widget(find.byType(HtmlTable));
}

class _Golden extends StatelessWidget {
  final String contents;

  const _Golden(this.contents);

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(8.0),
          child: HtmlWidget(contents),
        ),
      );
}
