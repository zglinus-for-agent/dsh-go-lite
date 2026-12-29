// Bounded validation helpers shared by the theme pack validator and library.

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as image;

const themeArchiveByteCap = 64 * 1024 * 1024;
const themeArchiveExpandedCap = 64 * 1024 * 1024;
const themeArchiveEntryCap = 256;
const themeJsonDepthCap = 64;

class ThemeArchiveException implements Exception {
  const ThemeArchiveException(this.code, [this.path]);

  final String code;
  final String? path;

  @override
  String toString() => 'ThemeArchiveException($code${path == null ? '' : ': $path'})';
}

void _need(bool condition, String code, [String? path]) {
  if (!condition) throw ThemeArchiveException(code, path);
}

/// Alias key for a file name: case-folded, so two spellings cannot target one name.
String themeNameAlias(String name) => name.toLowerCase();

bool _hasUtf8Bom(Uint8List bytes) =>
    bytes.length >= 3 && bytes[0] == 0xef && bytes[1] == 0xbb && bytes[2] == 0xbf;

/// A ZIP directory inspected with size, path and duplicate limits before any
/// member is decompressed.
class ThemeArchive {
  ThemeArchive._(this._files);

  final Map<String, ArchiveFile> _files;

  Set<String> get fileNames => Set.unmodifiable(_files.keys);

  /// An exact root name, or that name in one enclosing top folder.
  List<String> manifestPaths(String basename) =>
      _files.keys.where((n) => n == basename || (n.endsWith('/$basename') && n.split('/').length == 2)).toList();

  static ThemeArchive read(Uint8List bytes) {
    _need(bytes.length <= themeArchiveByteCap, 'archive-size');
    try {
      final archive = ZipDecoder().decodeBytes(bytes, verify: true);
      final files = <String, ArchiveFile>{};
      final aliases = <String>{};
      var expanded = 0;
      var count = 0;
      for (final file in archive.files) {
        _need(++count <= themeArchiveEntryCap, 'archive-entries');
        final name = file.name;
        final directory = name.endsWith('/');
        if (directory) continue;
        final parts = name.split('/');
        _need(
          name.isNotEmpty &&
              !name.startsWith('/') &&
              !name.contains('\\') &&
              !name.contains('\u0000') &&
              parts.every((p) => p.isNotEmpty && p != '.' && p != '..' && !p.contains(':')),
          'archive-path',
          name,
        );
        _need(aliases.add(themeNameAlias(name)), 'archive-duplicate', name);
        _need(file.size >= 0 && file.size <= themeArchiveExpandedCap - expanded, 'archive-expanded-size', name);
        expanded += file.size;
        files[name] = file;
      }
      return ThemeArchive._(files);
    } on ThemeArchiveException {
      rethrow;
    } on Object {
      throw const ThemeArchiveException('archive-invalid');
    }
  }

  Uint8List readFile(String path, {required int maxBytes}) {
    final file = _files[path];
    _need(file != null, 'archive-member-missing', path);
    final entry = file!;
    _need(maxBytes >= 0 && entry.size <= maxBytes, 'archive-member-size', path);
    try {
      final data = entry.readBytes();
      _need(data != null, 'archive-member-invalid', path);
      _need(data!.length <= maxBytes, 'archive-member-size', path);
      return data;
    } on ThemeArchiveException {
      rethrow;
    } on Object {
      throw ThemeArchiveException('archive-member-invalid', path);
    }
  }
}

/// Strict bounded JSON: duplicate keys are refused before a Map can collapse them.
Object? decodeThemeJson(Uint8List bytes, {int maxBytes = 256 * 1024}) {
  _need(bytes.length <= maxBytes, 'pack-size');
  _need(!_hasUtf8Bom(bytes), 'json-bom');
  try {
    return _ThemeJsonReader(utf8.decode(bytes)).read();
  } on ThemeArchiveException {
    rethrow;
  } on FormatException {
    throw const ThemeArchiveException('json-syntax');
  }
}

void _checkUnicode(String value) {
  for (var i = 0; i < value.length; i++) {
    final c = value.codeUnitAt(i);
    if (c >= 0xd800 && c <= 0xdbff) {
      _need(
        i + 1 < value.length && value.codeUnitAt(i + 1) >= 0xdc00 && value.codeUnitAt(i + 1) <= 0xdfff,
        'json-unicode',
      );
      i++;
    } else {
      _need(c < 0xdc00 || c > 0xdfff, 'json-unicode');
    }
  }
}

class _ThemeJsonReader {
  _ThemeJsonReader(this.text);
  final String text;
  int at = 0;
  static final number = RegExp(r'-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?');

  void whitespace() {
    while (at < text.length &&
        (text.codeUnitAt(at) == 32 ||
            text.codeUnitAt(at) == 9 ||
            text.codeUnitAt(at) == 10 ||
            text.codeUnitAt(at) == 13)) {
      at++;
    }
  }

  bool take(String char) {
    whitespace();
    if (at < text.length && text[at] == char) {
      at++;
      return true;
    }
    return false;
  }

  Object? read() {
    final value = valueAt(0);
    whitespace();
    _need(at == text.length, 'json-syntax');
    return value;
  }

  String string() {
    whitespace();
    _need(at < text.length && text[at] == '"', 'json-syntax');
    final start = at++;
    while (at < text.length) {
      final c = text.codeUnitAt(at++);
      if (c == 34) {
        final result = jsonDecode(text.substring(start, at)) as String;
        _checkUnicode(result);
        return result;
      }
      if (c == 92) at++; // jsonDecode validates this escape, including \u.
    }
    throw const ThemeArchiveException('json-syntax');
  }

  Object? valueAt(int depth) {
    _need(depth <= themeJsonDepthCap, 'json-depth');
    whitespace();
    _need(at < text.length, 'json-syntax');
    final c = text[at];
    if (c == '"') return string();
    if (c == '{') {
      at++;
      final map = <String, Object?>{};
      if (take('}')) return map;
      do {
        _need(depth + 1 <= themeJsonDepthCap, 'json-depth');
        final key = string();
        _need(!map.containsKey(key), 'json-duplicate-key', key);
        _need(take(':'), 'json-syntax');
        map[key] = valueAt(depth + 1);
      } while (take(','));
      _need(take('}'), 'json-syntax');
      return map;
    }
    if (c == '[') {
      at++;
      final list = <Object?>[];
      if (take(']')) return list;
      do {
        list.add(valueAt(depth + 1));
      } while (take(','));
      _need(take(']'), 'json-syntax');
      return list;
    }
    for (final literal in const {'true': true, 'false': false, 'null': null}.entries) {
      if (text.startsWith(literal.key, at)) {
        at += literal.key.length;
        return literal.value;
      }
    }
    final match = number.matchAsPrefix(text, at);
    _need(match != null, 'json-syntax');
    at = match!.end;
    final result = jsonDecode(match[0]!) as num;
    _need(result.isFinite, 'json-number');
    return result;
  }
}

/// PNG canvas (width, height) from the IHDR chunk.
(int, int)? pngSize(Uint8List bytes) {
  const signature = [137, 80, 78, 71, 13, 10, 26, 10];
  if (bytes.length < 24) return null;
  for (var i = 0; i < 8; i++) {
    if (bytes[i] != signature[i]) return null;
  }
  if (String.fromCharCodes(bytes.sublist(12, 16)) != 'IHDR') return null;
  final data = ByteData.sublistView(bytes);
  return (data.getUint32(16), data.getUint32(20));
}

/// Whether the PNG decodes whole.
bool pngIntact(Uint8List bytes) {
  final size = pngSize(bytes);
  if (size == null) return false;
  try {
    final decoded = image.PngDecoder().decode(bytes);
    return decoded != null && decoded.width == size.$1 && decoded.height == size.$2 && decoded.numFrames == 1;
  } on Object {
    return false;
  }
}
