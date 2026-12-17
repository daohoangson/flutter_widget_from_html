import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '_.dart';

void main() {
  const sizingConstraints = 'height≥0.0,height=auto,width≥0.0,width=auto';
  const src = 'http://domain.com/transparent.gif';

  testWidgets('renders CachedNetworkImage', (WidgetTester tester) async {
    const html = '<img src="$src" />';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[CssSizing:$sizingConstraints,child='
        '[CachedNetworkImage:imageUrl=$src]'
        ']',
      ),
    );
  });

  testWidgets('renders Image for data uri', (WidgetTester tester) async {
    const html = '<img src="$kDataUri" />';
    await explain(tester, html);
    final finder = find.byType(Image);
    expect(finder, findsOneWidget);
    final image = tester.widget<Image>(finder);
    await tester.runAsync(() => precacheImage(
          image.image,
          tester.element(finder),
          onError: (error, _) => fail('Could not decode data URI: $error'),
        ));
  });

  testWidgets('renders progress indicator', (WidgetTester tester) async {
    const html = '<img src="${src}yolo" />';
    final explained = await explain(
      tester,
      html,
      useExplainer: false,
    );
    expect(explained, contains('CircularProgressIndicator'));
  });

  testWidgets('renders raw image', (WidgetTester tester) async {
    const html = '<img src="$src" />';
    final explained = await explain(tester, html, useExplainer: false);
    expect(explained, contains('RawImage'));
  });

  testWidgets('handles error', (WidgetTester tester) async {
    const html = '<img src="http://domain.com/error.jpg" />';
    final explained = await explain(tester, html, useExplainer: false);
    expect(explained, contains('Text("❌")'));
  });
}
