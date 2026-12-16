import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:flutter_widget_from_html_core/src/internal/data_uri_image.dart';

import '../_.dart';

class _CountingBinding extends AutomatedTestWidgetsFlutterBinding {
  int codecLoads = 0;
  @override
  Future<ui.Codec> instantiateImageCodecWithSize(
    ui.ImmutableBuffer buffer, {
    ui.TargetImageSizeCallback? getTargetSize,
  }) {
    codecLoads++;
    return super
        .instantiateImageCodecWithSize(buffer, getTargetSize: getTargetSize);
  }
}

void main() {
  final binding = _CountingBinding();
  testWidgets('equal URI values across img and CSS use the same cache key',
      (t) async {
    await t.pumpWidget(const MaterialApp(
        home: Column(children: [
      HtmlWidget('<img src="$kDataUri">'),
      HtmlWidget('<div style="background-image: url($kDataUri)">probe</div>'),
    ])));
    final img = t.widget<Image>(find.byType(Image)).image;
    final decoration = t
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((d) => d.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.image)
        .whereType<DecorationImage>()
        .single;
    expect(decoration.image, isNot(same(img)));
    expect(decoration.image, img);
  });

  testWidgets('20 resolves load one codec; eviction loads it again', (t) async {
    final cache = binding.imageCache
      ..clear()
      ..clearLiveImages();
    final before = binding.codecLoads;
    final counts = await t.runAsync(() async {
      final context = t.element(find.byType(View));
      final original = WidgetFactory().imageProviderFromDataUri(kDataUri)!;
      for (var i = 0; i < 20; i++) {
        final copy = String.fromCharCodes(kDataUri.codeUnits);
        expect(identical(copy, kDataUri), isFalse);
        await precacheImage(
            WidgetFactory().imageProviderFromDataUri(copy)!, context);
        await t.pump();
      }
      final hitCount = binding.codecLoads - before;
      final entryCount = cache.currentSize;
      expect(await original.evict(), isTrue);
      await precacheImage(original, context);
      await t.pump();
      return (hitCount, entryCount, binding.codecLoads - before);
    });
    expect(counts, (1, 1, 2));
    cache.clear();
    cache.clearLiveImages();
  });

  testWidgets('malformed base64 reports a stream error without a codec load',
      (t) async {
    final loads = binding.codecLoads;
    final factory = WidgetFactory();
    expect(factory.imageProviderFromDataUri('data:image/png;base64,'), isNull);
    expect(
        factory.imageProviderFromDataUri('data:image/png;unknown,aaa'), isNull);
    final image =
        factory.imageProviderFromDataUri('data:image/png;base64,!!!')!;
    final error = await t.runAsync(() async {
      final done = Completer<Object>();
      final stream = image.resolve(ImageConfiguration.empty);
      final listener = ImageStreamListener((frame, _) {
        frame.dispose();
        done.complete(StateError('Invalid base64 resolved as an image'));
      }, onError: (error, _) => done.complete(error));
      stream.addListener(listener);
      try {
        return await done.future;
      } finally {
        stream.removeListener(listener);
      }
    });
    expect(error, isA<FormatException>());
    expect(binding.codecLoads, loads);
    final key = await image.obtainKey(ImageConfiguration.empty);
    expect(binding.imageCache.statusForKey(key).pending, isFalse);
  });

  test('key includes scale and keeps encoded payload out of diagnostics', () {
    final one = DataUriImage.tryParse(kDataUri)!;
    final two = DataUriImage.tryParse(kDataUri, scale: 2)!;
    expect(one, isNot(two));
    expect(one.toString(), isNot(contains(kDataUri)));
  });
}
