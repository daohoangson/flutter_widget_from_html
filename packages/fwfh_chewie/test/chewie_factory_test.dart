import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fwfh_chewie/fwfh_chewie.dart';

import '_.dart';
import 'mock_video_player_platform.dart';

void main() {
  const src = 'http://domain.com/video.mp4';
  const defaultAspectRatio = '1.78';

  mockVideoPlayerPlatform();

  testWidgets('renders video player with src attribute', (tester) async {
    const html = '<video src="$src"></video>';
    final e = await explain(tester, html);
    expect(e, equals('[VideoPlayer:url=$src,aspectRatio=$defaultAspectRatio]'));
  });

  testWidgets('renders video player with SOURCE child tag', (tester) async {
    const html = '<video><source src="$src"></video>';
    final e = await explain(tester, html);
    expect(e, equals('[VideoPlayer:url=$src,aspectRatio=$defaultAspectRatio]'));
  });

  group('renders progress indicator', () {
    const html = '<video><source src="$src"></video>';
    Future<String> progressIndicatorExplain(WidgetTester tester) async {
      final explained = await explain(
        tester,
        html,
        delay: Duration.zero,
        useExplainer: false,
      );
      return explained;
    }

    testWidgets('renders material style (Android)', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final explained = await progressIndicatorExplain(tester);
      expect(explained, contains('CircularProgressIndicator'));
      expect(explained, isNot(contains('CupertinoActivityIndicator')));
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('renders cupertino style (iOS)', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final explained = await progressIndicatorExplain(tester);
      expect(explained, contains('CupertinoActivityIndicator'));
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('useExplainer: false', () {
    const html = '<video><source src="$src"></video>';
    Future<String> explainWithoutExplainer(WidgetTester tester) async {
      final explained = await explain(tester, html, useExplainer: false);
      return explained;
    }

    testWidgets('renders video player (Android)', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final explained = await explainWithoutExplainer(tester);
      expect(explained, contains('Chewie(state: ChewieState)'));
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('renders video player (iOS)', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final explained = await explainWithoutExplainer(tester);
      expect(explained, contains('Chewie(state: ChewieState)'));
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('skips video player (linux)', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      final explained = await explainWithoutExplainer(tester);
      expect(explained, isNot(contains('Chewie(state: ChewieState)')));
      debugDefaultTargetPlatformOverride = null;
    });
  });

  testWidgets('renders video player with specified dimensions', (tester) async {
    const html = '<video width="400" height="300"><source src="$src"></video>';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[VideoPlayer:'
        'url=$src,'
        'aspectRatio=1.33,'
        'autoResize=false'
        ']',
      ),
    );
  });

  testWidgets('renders video player with autoplay', (tester) async {
    const html = '<video autoplay><source src="$src"></video>';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[VideoPlayer:'
        'url=$src,'
        'aspectRatio=$defaultAspectRatio,'
        'autoplay=true'
        ']',
      ),
    );
  });

  testWidgets('renders video player with controls', (tester) async {
    const html = '<video controls><source src="$src"></video>';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[VideoPlayer:'
        'url=$src,'
        'aspectRatio=$defaultAspectRatio,'
        'controls=true'
        ']',
      ),
    );
  });

  testWidgets('renders video player with loop', (tester) async {
    const html = '<video loop><source src="$src"></video>';
    final explained = await explain(tester, html);
    expect(
      explained,
      equals(
        '[VideoPlayer:'
        'url=$src,'
        'aspectRatio=$defaultAspectRatio,'
        'loop=true'
        ']',
      ),
    );
  });

  group('poster', () {
    testWidgets('renders video player with asset', (tester) async {
      const package = 'flutter_widget_from_html_core';
      const assetName = 'test/images/logo.png';
      const h = '<video poster="asset:$assetName?package=$package">'
          '<source src="$src"></video>';
      final explained = await explain(tester, h);
      expect(
        explained,
        equals(
          '[VideoPlayer:'
          'url=$src,'
          'aspectRatio=$defaultAspectRatio,'
          'poster=[Image:image=AssetImage(bundle: null, name: "packages/$package/$assetName")]'
          ']',
        ),
      );
    });

    testWidgets('renders video player with data uri', (tester) async {
      const h = '<video poster="$kDataUri"><source src="$src"></video>';
      await explain(tester, h);
      final finder = find.byType(VideoPlayer);
      final video = tester.widget<VideoPlayer>(finder);
      expect(video.url, src);
      expect(video.aspectRatio.toStringAsFixed(2), defaultAspectRatio);
      expect(video.poster, isA<Image>());
      final poster = video.poster! as Image;
      await tester.runAsync(() => precacheImage(
            poster.image,
            tester.element(finder),
            onError: (error, _) => fail('Could not decode data URI: $error'),
          ));
    });

    testWidgets('renders video player with url', (tester) async {
      const posterSrc = 'http://domain.com/image.png';
      const html = '<video poster="$posterSrc"><source src="$src"></video>';
      final explained = await explain(tester, html);
      expect(
        explained,
        equals(
          '[VideoPlayer:'
          'url=$src,'
          'aspectRatio=$defaultAspectRatio,'
          'poster=[Image:image=NetworkImage("$posterSrc", scale: 1.0)]'
          ']',
        ),
      );
    });
  });

  group('errors', () {
    testWidgets('no source', (tester) async {
      const html = '<video></video>';
      final explained = await explain(tester, html);
      expect(explained, equals('[widget0]'));
    });

    testWidgets('bad source (cannot build full url)', (tester) async {
      const html = '<video><source src="bad"></video>';
      final explained = await explain(tester, html);
      expect(explained, equals('[widget0]'));
    });

    testWidgets('initialization error', (tester) async {
      const html =
          '<video><source src="http://domain.com/init/error.mp4"></video>';
      final explained = await explain(tester, html, useExplainer: false);
      expect(explained, contains('Text("❌")'));
    });
  });
}
