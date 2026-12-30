import 'package:csslib/parser.dart' as css;
import 'package:csslib/visitor.dart' as css;

import '../external/csslib.dart';

const _maxEntries = 512;
final _cache = <String, List<css.Declaration>>{};

/// Parses inline CSS declarations (the body of a `style` attribute).
///
/// Results are memoized in a bounded LRU cache keyed by [declarations],
/// the returned list is unmodifiable and may be shared between elements.
List<css.Declaration> parseDeclarations(String declarations) {
  final existing = _cache.remove(declarations);
  if (existing != null) {
    _cache[declarations] = existing;
    return existing;
  }

  final errors = <css.Message>[];
  final all = _tryParse(declarations, errors);
  final parsed = List<css.Declaration>.unmodifiable(
    all != null && errors.isEmpty
        ? all
        : _split(declarations).expand((d) => _tryParse(d) ?? const []),
  );

  if (_cache.length >= _maxEntries) {
    _cache.remove(_cache.keys.first);
  }
  return _cache[declarations] = parsed;
}

List<css.Declaration>? _tryParse(
  String declarations, [
  List<css.Message>? errors,
]) {
  // csslib would read the closing brace as part of an unclosed URL.
  final isUrlUnclosed =
      declarations.lastIndexOf('url(') > declarations.lastIndexOf(')');
  final closing = isUrlUnclosed ? '' : '}';

  try {
    return css
        .parse('*{$declarations$closing', errors: errors)
        .collectDeclarations();
  } catch (_) {
    // csslib throws various errors on invalid values, not a specific type.
    return null;
  }
}

/// Matches escapes, semicolons and the boundaries of whatever may hide them:
/// comments, strings, unquoted URLs and brackets.
final _tokenRegExp =
    RegExp(r'''\\[\s\S]|/\*|url\((?!\s*["'])|["'()\[\]{};\n]''');

Iterable<String> _split(String declarations) sync* {
  String? closing;
  var commentEnd = 0;
  final brackets = <String>[];
  var start = 0;
  for (final match in _tokenRegExp.allMatches(declarations)) {
    if (match.start < commentEnd) {
      continue;
    }

    final token = match[0]!;
    if (closing != null) {
      if (token == closing || (closing != ')' && token == '\n')) {
        closing = null;
      }
      continue;
    }

    switch (token) {
      case '/*':
        final end = declarations.indexOf('*/', match.end);
        commentEnd = end == -1 ? declarations.length : end + 2;
      case '"' || "'":
        closing = token;
      case 'url(':
        closing = ')';
      case '(':
        brackets.add(')');
      case '[':
        brackets.add(']');
      case '{':
        brackets.add('}');
      case ')' || ']' || '}':
        if (brackets.isNotEmpty && brackets.last == token) {
          brackets.removeLast();
        }
      case ';' when brackets.isEmpty:
        yield declarations.substring(start, match.start);
        start = match.end;
    }
  }
  yield declarations.substring(start);
}
