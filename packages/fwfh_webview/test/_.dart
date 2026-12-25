import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:fwfh_webview/fwfh_webview.dart';

import '../../core/test/_.dart' as helper;

String? webViewExplainer(helper.Explainer parent, Widget widget) {
  if (widget is WebView) {
    final allow =
        widget.allow?.isNotEmpty == true ? ',allow=${widget.allow}' : '';
    final allowFullscreen = widget.allowFullscreen
        ? ',allowFullscreen=${widget.allowFullscreen}'
        : '';
    final debuggingEnabled = widget.debuggingEnabled
        ? ',debuggingEnabled=${widget.debuggingEnabled}'
        : '';
    final gestureRecognizers = widget.gestureRecognizers.isNotEmpty
        ? ',gestureRecognizers=${widget.gestureRecognizers}'
        : '';
    final mediaPlaybackAlwaysAllow = widget.mediaPlaybackAlwaysAllow
        ? ',mediaPlaybackAlwaysAllow=${widget.mediaPlaybackAlwaysAllow}'
        : '';
    final referer = widget.referer != null ? ',referer=${widget.referer}' : '';
    final unsupportedWorkaroundForIssue37 =
        !widget.unsupportedWorkaroundForIssue37
            ? ',unsupportedWorkaroundForIssue37='
                '${widget.unsupportedWorkaroundForIssue37}'
            : '';
    final userAgent = widget.userAgent?.isNotEmpty == true
        ? ',userAgent=${widget.userAgent}'
        : '';

    return '[WebView:url=${widget.url}'
        ',aspectRatio=${widget.aspectRatio.toStringAsFixed(2)}'
        "$allow"
        "$allowFullscreen"
        "${widget.autoResize ? ',autoResize=${widget.autoResize}' : ''}"
        '$debuggingEnabled'
        '$gestureRecognizers'
        "${!widget.js ? ',js=${widget.js}' : ''}"
        '$mediaPlaybackAlwaysAllow'
        '$referer'
        '$unsupportedWorkaroundForIssue37'
        '$userAgent'
        ']';
  }

  return null;
}

Future<String> explain(
  WidgetTester tester,
  String html, {
  Uri? baseUrl,
  bool useExplainer = true,
}) =>
    helper.explain(
      tester,
      null,
      explainer: webViewExplainer,
      hw: HtmlWidget(
        html,
        baseUrl: baseUrl,
        key: helper.hwKey,
        factoryBuilder: () => WebViewWidgetFactory(),
      ),
      useExplainer: useExplainer,
    );

class WebViewWidgetFactory extends WidgetFactory with WebViewFactory {}
