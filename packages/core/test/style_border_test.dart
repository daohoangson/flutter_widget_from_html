import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';

import '_.dart';

const _border1 = '1.0@solid#FF001234';
const _border2 = '2.0@solid#FF001234';

void main() {
  testWidgets('renders text without border', (WidgetTester tester) async {
    const html = '<span>Foo</span>';
    final explained = await explain(tester, html);
    expect(explained, equals('[RichText:(:Foo)]'));
  });

  group('3 values', () {
    const expected = '[Container:'
        'border=2.0@solid#FFFF0000,'
        'child=[RichText:(:Foo)]]';

    testWidgets('parses width style color', (WidgetTester tester) async {
      const html = '<span style="border: 2px solid red">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals(expected));
    });

    testWidgets('parses width color style', (WidgetTester tester) async {
      const html = '<span style="border: 2px red solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals(expected));
    });

    testWidgets('parses style width color', (WidgetTester tester) async {
      const html = '<span style="border: solid 2px red">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals(expected));
    });

    testWidgets('parses style color width', (WidgetTester tester) async {
      const html = '<span style="border: solid red 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals(expected));
    });

    testWidgets('parses color width style', (WidgetTester tester) async {
      const html = '<span style="border: red 2px solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals(expected));
    });

    testWidgets('parses color style width', (WidgetTester tester) async {
      const html = '<span style="border: red solid 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals(expected));
    });

    testWidgets('renders currentcolor', (WidgetTester tester) async {
      const html = '<span style="border: currentcolor solid 1px">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, contains('1.0@solid#FF001234'));
    });
  });

  group('2 values', () {
    testWidgets('parses width style', (WidgetTester tester) async {
      const html = '<span style="border: 2px solid">Foo</span>';
      final e = await explain(tester, html);
      expect(e, equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'));
    });

    testWidgets('ignores width color', (WidgetTester tester) async {
      const html = '<span style="border: 2px red">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('parses style width', (WidgetTester tester) async {
      const html = '<span style="border: 2px solid">Foo</span>';
      final e = await explain(tester, html);
      expect(e, equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'));
    });

    testWidgets('ignores style color', (WidgetTester tester) async {
      const html = '<span style="border: 2px red">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('ignores color width', (WidgetTester tester) async {
      const html = '<span style="border: red 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('parses color style', (WidgetTester tester) async {
      const html = '<span style="border: red solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=1.0@solid#FFFF0000,'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });
  });

  group('1 value', () {
    testWidgets('ignores width', (WidgetTester tester) async {
      const html = '<span style="border: 1px">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('parses style', (WidgetTester tester) async {
      const html = '<span style="border: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals('[Container:border=$_border1,child=[RichText:(:Foo)]]'),
      );
    });

    testWidgets('ignores color', (WidgetTester tester) async {
      const html = '<span style="border: red">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });
  });

  testWidgets('renders dashed as solid', (WidgetTester tester) async {
    const html = '<span style="border: dashed">Foo</span>';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals('[Container:border=$_border1,child=[RichText:(:Foo)]]'),
    );
  });

  testWidgets('renders dotted as solid', (WidgetTester tester) async {
    const html = '<span style="border: dotted">Foo</span>';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals('[Container:border=$_border1,child=[RichText:(:Foo)]]'),
    );
  });

  testWidgets('renders double as solid', (WidgetTester tester) async {
    const html = '<span style="border: double">Foo</span>';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals('[Container:border=$_border1,child=[RichText:(:Foo)]]'),
    );
  });

  testWidgets('renders with other text', (WidgetTester tester) async {
    const html = 'Foo <span style="border: solid">bar</span>';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[RichText:(:Foo '
        '[Container:border=$_border1,child=[RichText:(:bar)]]'
        ')]',
      ),
    );
  });

  testWidgets('stays inside margin', (WidgetTester tester) async {
    const html = '<div style="border: solid; margin: 1px">Foo</div>';
    final explained = await explainMargin(tester, html);
    expect(
      explained,
      equals(
        '[SizedBox:0.0x1.0],'
        '[HorizontalMargin:left=1,right=1,child='
        '[Container:border=$_border1,child='
        '[CssBlock:child='
        '[RichText:(:Foo)]]]'
        '],'
        '[SizedBox:0.0x1.0]',
      ),
    );
  });

  testWidgets('wraps child margin', (WidgetTester tester) async {
    const html =
        '<div style="border: solid"><div style="margin: 1px">Foo</div></div>';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[Container:border=$_border1,child='
        '[Column:children='
        '[SizedBox:0.0x1.0],'
        '[CssBlock:child=[HorizontalMargin:left=1,right=1,child=[CssBlock:child=[RichText:(:Foo)]]]],'
        '[SizedBox:0.0x1.0]'
        ']]',
      ),
    );
  });

  group('border-xxx', () {
    testWidgets('parses border-top', (WidgetTester tester) async {
      const html = '<span style="border-top: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=($_border1,none,none,none),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-block-start', (WidgetTester tester) async {
      const html = '<span style="border-block-start: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=($_border1,none,none,none),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-right', (WidgetTester tester) async {
      const html = '<span style="border-right: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=(none,$_border1,none,none),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-bottom', (WidgetTester tester) async {
      const html = '<span style="border-bottom: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=(none,none,$_border1,none),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-block-end', (WidgetTester tester) async {
      const html = '<span style="border-block-end: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=(none,none,$_border1,none),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-left', (WidgetTester tester) async {
      const html = '<span style="border-left: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=(none,none,none,$_border1),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    group('parses border-inline-start', () {
      const html = '<span style="border-inline-start: solid">Foo</span>';

      testWidgets('ltr', (WidgetTester tester) async {
        final explained = await explain(tester, html);
        expect(
          explained,
          equals(
            '[Container:'
            'border=(none,none,none,$_border1),'
            'child=[RichText:(:Foo)]]',
          ),
        );
      });

      testWidgets('rtl', (WidgetTester tester) async {
        final explained = await explain(tester, html, rtl: true);
        expect(
          explained,
          equals(
            '[Container:'
            'border=(none,$_border1,none,none),'
            'child=[RichText:dir=rtl,(:Foo)]]',
          ),
        );
      });
    });

    group('parses border-inline-end', () {
      const html = '<span style="border-inline-end: solid">Foo</span>';

      testWidgets('ltr', (WidgetTester tester) async {
        final explained = await explain(tester, html);
        expect(
          explained,
          equals(
            '[Container:'
            'border=(none,$_border1,none,none),'
            'child=[RichText:(:Foo)]]',
          ),
        );
      });

      testWidgets('rtl', (WidgetTester tester) async {
        final explained = await explain(tester, html, rtl: true);
        expect(
          explained,
          equals(
            '[Container:'
            'border=(none,none,none,$_border1),'
            'child=[RichText:dir=rtl,(:Foo)]]',
          ),
        );
      });
    });
  });

  group('radius', () {
    testWidgets('parses border-radius one value in em', (tester) async {
      const html = '<span style="border-radius: 1em">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[10.0, 10.0, 10.0, 10.0, 10.0, 10.0, 10.0, 10.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius one value in pt', (tester) async {
      const html = '<span style="border-radius: 3pt">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius one value in px', (tester) async {
      const html = '<span style="border-radius: 1px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius two values', (WidgetTester tester) async {
      const html = '<span style="border-radius: 1px 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 1.0, 2.0, 2.0, 1.0, 1.0, 2.0, 2.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius three values', (tester) async {
      const html = '<span style="border-radius: 1px 2px 3px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 2.0, 2.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius four values', (tester) async {
      const html = '<span style="border-radius: 1px 2px 3px 4px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 4.0, 4.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius one slash one', (tester) async {
      const html = '<span style="border-radius: 1px / 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 1.0, 2.0, 1.0, 2.0, 1.0, 2.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius one slash two', (tester) async {
      const html = '<span style="border-radius: 1px / 2px 3px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 1.0, 3.0, 1.0, 2.0, 1.0, 3.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius one slash three', (tester) async {
      const html = '<span style="border-radius: 1px / 2px 3px 4px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 1.0, 3.0, 1.0, 4.0, 1.0, 3.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius one slash four', (tester) async {
      const html =
          '<span style="border-radius: 1px / 2px 3px 4px 5px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 1.0, 3.0, 1.0, 4.0, 1.0, 5.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius two slash one', (tester) async {
      const html = '<span style="border-radius: 1px 3px / 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 2.0, 1.0, 2.0, 3.0, 2.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius two slash two', (tester) async {
      const html = '<span style="border-radius: 1px 3px / 2px 4px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 4.0, 1.0, 2.0, 3.0, 4.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius two slash three', (tester) async {
      const html =
          '<span style="border-radius: 1px 3px / 2px 4px 5px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 4.0, 1.0, 5.0, 3.0, 4.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius two slash four', (tester) async {
      const html =
          '<span style="border-radius: 1px 3px / 2px 4px 5px 6px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 4.0, 1.0, 5.0, 3.0, 6.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius three slash one', (tester) async {
      const html = '<span style="border-radius: 1px 3px 4px / 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 2.0, 4.0, 2.0, 3.0, 2.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius three slash two', (tester) async {
      const html =
          '<span style="border-radius: 1px 3px 4px / 2px 5px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 5.0, 4.0, 2.0, 3.0, 5.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius three slash three', (tester) async {
      const html =
          '<span style="border-radius: 1px 3px 4px / 2px 5px 6px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 5.0, 4.0, 6.0, 3.0, 5.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius three slash four', (tester) async {
      const html =
          '<span style="border-radius: 1px 3px 4px / 2px 5px 6px 7px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 5.0, 4.0, 6.0, 3.0, 7.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius four slash one', (tester) async {
      const html =
          '<span style="border-radius: 1px 3px 4px 5px / 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 2.0, 4.0, 2.0, 5.0, 2.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius four slash two', (tester) async {
      const html =
          '<span style="border-radius: 1px 3px 4px 5px / 2px 6px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 6.0, 4.0, 2.0, 5.0, 6.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius four slash three', (tester) async {
      const html =
          '<span style="border-radius: 1px 3px 4px 5px / 2px 6px 7px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 6.0, 4.0, 7.0, 5.0, 6.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-radius four slash four', (tester) async {
      const html =
          '<span style="border-radius: 1px 3px 4px 5px / 2px 6px 7px 8px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 3.0, 6.0, 4.0, 7.0, 5.0, 8.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-top-left-radius one value', (tester) async {
      const html = '<span style="border-top-left-radius: 1px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-top-left-radius two value', (tester) async {
      const html = '<span style="border-top-left-radius: 1px 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[1.0, 2.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-top-right-radius one value', (tester) async {
      const html = '<span style="border-top-right-radius: 1px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-top-right-radius two value', (tester) async {
      const html = '<span style="border-top-right-radius: 1px 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[0.0, 0.0, 1.0, 2.0, 0.0, 0.0, 0.0, 0.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-bottom-right-radius one value', (tester) async {
      const html = '<span style="border-bottom-right-radius: 1px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-bottom-right-radius two value', (tester) async {
      const html =
          '<span style="border-bottom-right-radius: 1px 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[0.0, 0.0, 0.0, 0.0, 1.0, 2.0, 0.0, 0.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-bottom-left-radius one value', (tester) async {
      const html = '<span style="border-bottom-left-radius: 1px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('parses border-bottom-left-radius two value', (tester) async {
      const html =
          '<span style="border-bottom-left-radius: 1px 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'radius=[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 2.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('#959: border-radius then border', (tester) async {
      const html = '<span style="border-radius: 1px; '
          'border: solid 2px red;">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:border=2.0@solid#FFFF0000,'
          'radius=[1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('#959: border then border-radius', (tester) async {
      const html = '<span style="border: solid 2px red; '
          'border-radius: 1px;">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:border=2.0@solid#FFFF0000,'
          'radius=[1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0],'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('#1560: border-radius with background-color and margin',
        (tester) async {
      const html = '<span style="border-radius: 1px; '
          'background-color: red; margin-right: 1px;">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[HorizontalMargin:left=0,right=1,child='
          '[Container:color=#FFFF0000,'
          'radius=[1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0],'
          'child=[RichText:(:Foo)]]]',
        ),
      );
    });

    testWidgets('#1560: block border-radius with background-color clips',
        (tester) async {
      const html =
          '<section style="border-radius: 1px; background-color: red;">'
          'Foo</section>';
      await explain(tester, html);

      final container =
          tester.widgetList<Container>(find.byType(Container)).firstWhere(
                (c) => (c.decoration as BoxDecoration?)?.borderRadius != null,
              );
      expect(container.clipBehavior, equals(Clip.hardEdge));
    });

    testWidgets('ignore radius if border is not uniform and radius is zero',
        (t) async {
      // https://github.com/daohoangson/flutter_widget_from_html/issues/909
      // border-bottom-right-radius: 0px is non-zero in object identity but
      // effectively zero — no CustomPaint overhead should be added.
      const html = '<section style="border-bottom: 1px solid rgb(62, 62, 62); '
          'border-bottom-right-radius: 0px;">Foo</section>';
      final explained = await explain(t, html);
      expect(
        explained,
        equals(
          '[Container:border=(none,none,1.0@solid#FF3E3E3E,none),child='
          '[CssBlock:child=[RichText:(:Foo)]]]',
        ),
      );
    });

    testWidgets('applies radius when border is not uniform', (t) async {
      const html = '<section style="border-bottom: 1px solid red; '
          'border-radius: 10px;">Foo</section>';
      final explained = await explain(t, html);
      expect(
        explained,
        equals(
          '[CustomPaint:child='
          '[Container:radius=[10.0, 10.0, 10.0, 10.0, 10.0, 10.0, 10.0, 10.0],child='
          '[CssBlock:child=[RichText:(:Foo)]]]]',
        ),
      );
    });
  });

  group('overwriting', () {
    testWidgets('overwrites border with border-top', (tester) async {
      const html =
          '<span style="border: solid; border-top: 2px solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=($_border2,$_border1,$_border1,$_border1),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('overwrites border with border-block-start', (tester) async {
      const html =
          '<span style="border: solid; border-block-start: 2px solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=($_border2,$_border1,$_border1,$_border1),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('overwrites border with border-right', (tester) async {
      const html =
          '<span style="border: solid; border-right: 2px solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=($_border1,$_border2,$_border1,$_border1),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('overwrites border with border-bottom', (tester) async {
      const html =
          '<span style="border: solid; border-bottom: 2px solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=($_border1,$_border1,$_border2,$_border1),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('overwrites border with border-block-end', (tester) async {
      const html =
          '<span style="border: solid; border-block-end: 2px solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=($_border1,$_border1,$_border2,$_border1),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('overwrites border with border-left', (tester) async {
      const html =
          '<span style="border: solid; border-left: 2px solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=($_border1,$_border1,$_border1,$_border2),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    group('overwrites border with border-inline-start', () {
      const html =
          '<span style="border: solid; border-inline-start: 2px solid">Foo</span>';

      testWidgets('ltr', (tester) async {
        final explained = await explain(tester, html);
        expect(
          explained,
          equals(
            '[Container:'
            'border=($_border1,$_border1,$_border1,$_border2),'
            'child=[RichText:(:Foo)]]',
          ),
        );
      });

      testWidgets('rtl', (tester) async {
        final explained = await explain(tester, html, rtl: true);
        expect(
          explained,
          equals(
            '[Container:'
            'border=($_border1,$_border2,$_border1,$_border1),'
            'child=[RichText:dir=rtl,(:Foo)]]',
          ),
        );
      });
    });

    group('overwrites border with border-inline-end', () {
      const html =
          '<span style="border: solid; border-inline-end: 2px solid">Foo</span>';

      testWidgets('ltr', (tester) async {
        final explained = await explain(tester, html);
        expect(
          explained,
          equals(
            '[Container:'
            'border=($_border1,$_border2,$_border1,$_border1),'
            'child=[RichText:(:Foo)]]',
          ),
        );
      });

      testWidgets('rtl', (tester) async {
        final explained = await explain(tester, html, rtl: true);
        expect(
          explained,
          equals(
            '[Container:'
            'border=($_border1,$_border1,$_border1,$_border2),'
            'child=[RichText:dir=rtl,(:Foo)]]',
          ),
        );
      });
    });

    testWidgets('ovewrites border-top with border', (tester) async {
      const html =
          '<span style="border-top: solid; border: 2px solid">Foo</span>';
      final e = await explain(tester, html);
      expect(e, equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'));
    });

    testWidgets('ovewrites border-block-start with border', (tester) async {
      const html =
          '<span style="border-block-start: solid; border: 2px solid">Foo</span>';
      final e = await explain(tester, html);
      expect(e, equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'));
    });

    testWidgets('ovewrites border-right with border', (tester) async {
      const html =
          '<span style="border-right: solid; border: 2px solid">Foo</span>';
      final e = await explain(tester, html);
      expect(e, equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'));
    });

    testWidgets('ovewrites border-bottom with border', (tester) async {
      const html =
          '<span style="border-bottom: solid; border: 2px solid">Foo</span>';
      final e = await explain(tester, html);
      expect(e, equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'));
    });

    testWidgets('ovewrites border-block-end with border', (tester) async {
      const html =
          '<span style="border-block-end: solid; border: 2px solid">Foo</span>';
      final e = await explain(tester, html);
      expect(e, equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'));
    });

    testWidgets('ovewrites border-left with border', (tester) async {
      const html =
          '<span style="border-left: solid; border: 2px solid">Foo</span>';
      final e = await explain(tester, html);
      expect(e, equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'));
    });

    testWidgets('ovewrites border-inline-start with border', (tester) async {
      const html =
          '<span style="border-inline-start: solid; border: 2px solid">Foo</span>';
      final e = await explain(tester, html);
      expect(e, equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'));
    });

    testWidgets('ovewrites border-inline-end with border', (tester) async {
      const html =
          '<span style="border-inline-end: solid; border: 2px solid">Foo</span>';
      final e = await explain(tester, html);
      expect(e, equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'));
    });

    testWidgets('overwrites style', (tester) async {
      const html = '<span style="border: solid; border-top: none">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=(none,$_border1,$_border1,$_border1),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('overwrites color', (tester) async {
      const html =
          '<span style="border: solid; border-top: solid red">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=(1.0@solid#FFFF0000,$_border1,$_border1,$_border1),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('overwrites width', (tester) async {
      const html =
          '<span style="border: solid; border-top: 2px solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=($_border2,$_border1,$_border1,$_border1),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('overwrites width and resets color', (tester) async {
      const html =
          '<span style="border: red solid; border-top: 2px solid">Foo</span>';
      final explained = await explain(tester, html);
      const borderRed = '1.0@solid#FFFF0000';
      expect(
        explained,
        equals(
          '[Container:'
          // this behavior is unintuitive but matches browser's implementations
          'border=($_border2,$borderRed,$borderRed,$borderRed),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });
  });

  group('isBlockElement', () {
    testWidgets('parses border', (WidgetTester tester) async {
      const html = '<div style="border: solid">Foo</div>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:border=$_border1,child='
          '[CssBlock:child='
          '[RichText:(:Foo)]]'
          ']',
        ),
      );
    });

    testWidgets('parses border-top', (WidgetTester tester) async {
      const html = '<div style="border-top: solid">Foo</div>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:border=($_border1,none,none,none),child='
          '[CssBlock:child='
          '[RichText:(:Foo)]]]',
        ),
      );
    });

    testWidgets('parses border-block-start', (WidgetTester tester) async {
      const html = '<div style="border-block-start: solid">Foo</div>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:border=($_border1,none,none,none),child='
          '[CssBlock:child='
          '[RichText:(:Foo)]]]',
        ),
      );
    });

    testWidgets('parses border-right', (WidgetTester tester) async {
      const html = '<div style="border-right: solid">Foo</div>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:border=(none,$_border1,none,none),child='
          '[CssBlock:child='
          '[RichText:(:Foo)]]]',
        ),
      );
    });

    testWidgets('parses border-bottom', (WidgetTester tester) async {
      const html = '<div style="border-bottom: solid">Foo</div>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:border=(none,none,$_border1,none),child='
          '[CssBlock:child='
          '[RichText:(:Foo)]]]',
        ),
      );
    });

    testWidgets('parses border-block-end', (WidgetTester tester) async {
      const html = '<div style="border-block-end: solid">Foo</div>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:border=(none,none,$_border1,none),child='
          '[CssBlock:child='
          '[RichText:(:Foo)]]]',
        ),
      );
    });

    testWidgets('parses border-left', (WidgetTester tester) async {
      const html = '<div style="border-left: solid">Foo</div>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:border=(none,none,none,$_border1),child='
          '[CssBlock:child='
          '[RichText:(:Foo)]]]',
        ),
      );
    });

    group('parses border-inline-start', () {
      const html = '<div style="border-inline-start: solid">Foo</div>';

      testWidgets('ltr', (WidgetTester tester) async {
        final explained = await explain(tester, html);
        expect(
          explained,
          equals(
            '[Container:border=(none,none,none,$_border1),child='
            '[CssBlock:child='
            '[RichText:(:Foo)]]]',
          ),
        );
      });

      testWidgets('rtl', (WidgetTester tester) async {
        final explained = await explain(tester, html, rtl: true);
        expect(
          explained,
          equals(
            '[Container:border=(none,$_border1,none,none),child='
            '[CssBlock:child='
            '[RichText:dir=rtl,(:Foo)]]]',
          ),
        );
      });
    });

    group('parses border-inline-end', () {
      const html = '<div style="border-inline-end: solid">Foo</div>';

      testWidgets('ltr', (WidgetTester tester) async {
        final explained = await explain(tester, html);
        expect(
          explained,
          equals(
            '[Container:border=(none,$_border1,none,none),child='
            '[CssBlock:child='
            '[RichText:(:Foo)]]]',
          ),
        );
      });

      testWidgets('rtl', (WidgetTester tester) async {
        final explained = await explain(tester, html, rtl: true);
        expect(
          explained,
          equals(
            '[Container:border=(none,none,none,$_border1),child='
            '[CssBlock:child='
            '[RichText:dir=rtl,(:Foo)]]]',
          ),
        );
      });
    });
  });

  group('border-style', () {
    testWidgets('solid alone produces no border', (WidgetTester tester) async {
      const html = '<span style="border-style: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('solid + width renders', (WidgetTester tester) async {
      const html =
          '<span style="border-style: solid; border-width: 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'),
      );
    });

    testWidgets('width before style renders', (WidgetTester tester) async {
      const html =
          '<span style="border-width: 2px; border-style: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'),
      );
    });

    testWidgets('2-value style with width renders',
        (WidgetTester tester) async {
      // 2 values: top/bottom and left/right — both render as solid
      const html =
          '<span style="border-style: solid dotted; border-width: 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals('[Container:border=$_border2,child=[RichText:(:Foo)]]'),
      );
    });

    testWidgets('none clears existing border', (WidgetTester tester) async {
      const html =
          '<span style="border: 2px solid red; border-style: none">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });
  });

  group('border-width', () {
    testWidgets('width alone produces no border', (WidgetTester tester) async {
      const html = '<span style="border-width: 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('4-value widths with style', (WidgetTester tester) async {
      const html =
          '<span style="border-width: 1px 2px 3px 4px; border-style: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=(1.0@solid#FF001234,2.0@solid#FF001234,3.0@solid#FF001234,4.0@solid#FF001234),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('2-value widths with style', (WidgetTester tester) async {
      const html =
          '<span style="border-width: 1px 2px; border-style: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=(1.0@solid#FF001234,2.0@solid#FF001234,1.0@solid#FF001234,2.0@solid#FF001234),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('3-value widths with style', (WidgetTester tester) async {
      const html =
          '<span style="border-width: 1px 2px 3px; border-style: solid">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:'
          'border=(1.0@solid#FF001234,2.0@solid#FF001234,3.0@solid#FF001234,2.0@solid#FF001234),'
          'child=[RichText:(:Foo)]]',
        ),
      );
    });

    testWidgets('overrides shorthand width', (WidgetTester tester) async {
      const html =
          '<span style="border: 1px solid red; border-width: 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals('[Container:border=2.0@solid#FFFF0000,child=[RichText:(:Foo)]]'),
      );
    });
  });

  group('border-color', () {
    testWidgets('color alone produces no border', (WidgetTester tester) async {
      const html = '<span style="border-color: red">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('color + style + width renders', (WidgetTester tester) async {
      const html =
          '<span style="border-color: red; border-style: solid; border-width: 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals('[Container:border=2.0@solid#FFFF0000,child=[RichText:(:Foo)]]'),
      );
    });

    testWidgets('overrides shorthand color', (WidgetTester tester) async {
      const html =
          '<span style="border: 1px solid red; border-color: blue">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals('[Container:border=1.0@solid#FF0000FF,child=[RichText:(:Foo)]]'),
      );
    });
  });

  group('standalone property cascade order', () {
    testWidgets('shorthand after standalone overrides',
        (WidgetTester tester) async {
      const html =
          '<span style="border-width: 2px; border: solid red">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals('[Container:border=1.0@solid#FFFF0000,child=[RichText:(:Foo)]]'),
      );
    });

    testWidgets('standalone after shorthand updates single component',
        (WidgetTester tester) async {
      const html =
          '<span style="border: 1px solid red; border-width: 2px">Foo</span>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals('[Container:border=2.0@solid#FFFF0000,child=[RichText:(:Foo)]]'),
      );
    });
  });

  group('empty', () {
    const windowSize = 100.0;

    testWidgets('renders DIV full width', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<div style="border: 1px solid"></div>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals('[Container:border=$_border1,child=[CssBlock:child=[widget0]]]'),
      );

      final size = tester.getSize(find.byType(Container));
      expect(size, equals(const Size(windowSize, 2)));
    });

    testWidgets('renders DIV with width', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<div style="border: 1px solid; width: 50px"></div>';
      await explain(tester, html);

      final size = tester.getSize(find.byType(Container));
      expect(size, equals(const Size(52, 2)));
    });

    testWidgets('renders DIV with height', (WidgetTester tester) async {
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<div style="border: 1px solid; height: 10px"></div>';
      await explain(tester, html);

      final size = tester.getSize(find.byType(Container));
      expect(size, equals(const Size(windowSize, 12)));
    });

    testWidgets('renders P in TD full width', (WidgetTester tester) async {
      // the usual email separator markup
      tester.setWindowSize(const Size(windowSize, windowSize));
      const html = '<table width="100%"><tr><td>Foo</td></tr>'
          '<tr><td><p style="border-top: 1px solid; width: 100%"></p>'
          '</td></tr></table>';
      await explain(tester, html);

      final cell = tester.getSize(find.byType(HtmlTableCell).last);
      final size = tester.getSize(find.byType(Container));
      expect(size, equals(Size(cell.width - 2, 1)));
    });

    testWidgets('renders SPAN inline', (WidgetTester tester) async {
      const html = 'Foo <span style="border: 1px solid"></span> bar';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[RichText:(:Foo '
          '[Container:border=$_border1,child=[widget0]]'
          '(: bar))]',
        ),
      );
    });
  });

  group('combos', () {
    testWidgets('renders with background & h2', (WidgetTester tester) async {
      const html = '<div style="background: red; border: solid">'
          '<h2>Foo</h2></div>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[Container:border=$_border1,color=#FFFF0000,child='
          '[Column:children='
          '[SizedBox:0.0x12.4],'
          '[CssBlock:child=[RichText:(@15.0+b:Foo)]],'
          '[SizedBox:0.0x12.4]'
          ']]',
        ),
      );
    });
  });

  group('error handling', () {
    testWidgets('3 values', (WidgetTester tester) async {
      const html = '<span style="border: a b c">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('2 values', (WidgetTester tester) async {
      const html = '<span style="border: a b">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('1 value', (WidgetTester tester) async {
      const html = '<span style="border: a">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('border zero', (WidgetTester tester) async {
      // https://github.com/daohoangson/flutter_widget_from_html/issues/1044
      const html = '<span style="border: 0 solid red">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });

    testWidgets('negative value', (WidgetTester tester) async {
      const html = '<span style="border: -1px">Foo</span>';
      final explained = await explain(tester, html);
      expect(explained, equals('[RichText:(:Foo)]'));
    });
  });
}
