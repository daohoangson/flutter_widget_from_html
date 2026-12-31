import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

final _dataUriRegExp = RegExp('^data:[^;]+;([^,]+),');

typedef _Payload = ({bool isBase64, int offset});

_Payload? _parse(String uri) {
  final match = _dataUriRegExp.matchAsPrefix(uri);
  if (match == null || match.end == uri.length) {
    return null;
  }
  return switch (match.group(1)) {
    'base64' => (isBase64: true, offset: match.end),
    'utf8' => (isBase64: false, offset: match.end),
    _ => null,
  };
}

Uint8List _decode(String uri, _Payload payload) {
  if (payload.isBase64) {
    return base64.decoder.convert(uri, payload.offset);
  }
  return Uint8List.fromList(uri.substring(payload.offset).codeUnits);
}

Uint8List? decodeDataUri(String uri) {
  final payload = _parse(uri);
  if (payload == null) {
    return null;
  }
  final bytes = _decode(uri, payload);
  return bytes.isEmpty ? null : bytes;
}

/// Supplies a value key to Flutter without allocating the encoded image bytes.
@immutable
class DataUriImage extends ImageProvider<DataUriImage> {
  final String _uri;
  final _Payload _payload;
  final double scale;

  const DataUriImage._(this._uri, this._payload, this.scale);

  static DataUriImage? tryParse(String uri, {double scale = 1.0}) {
    final payload = _parse(uri);
    return payload == null ? null : DataUriImage._(uri, payload, scale);
  }

  @override
  Future<DataUriImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    DataUriImage key,
    ImageDecoderCallback decode,
  ) =>
      MultiFrameImageStreamCompleter(
        codec: key._load(decode),
        scale: key.scale,
      );

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      final bytes = _decode(_uri, _payload);
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } catch (_) {
      // The cache may still be registering the pending key.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is DataUriImage && other.scale == scale && other._uri == _uri;

  @override
  int get hashCode => Object.hash(_uri, scale);

  // Do not write the URI payload to logs or Flutter timeline events.
  @override
  String toString() => 'DataUriImage(scale: $scale)';
}
