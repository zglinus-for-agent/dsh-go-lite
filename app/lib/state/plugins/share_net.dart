// The network the plugin market touches: npm version metadata (integrity,
// publisher, size). A seam so tests answer without a network.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the registry says about one npm version.
class NpmFacts {
  const NpmFacts({this.integrity, this.publisher, this.unpackedSize, this.description});

  /// `dist.integrity` (`sha512-…`).
  final String? integrity;

  /// `_npmUser.name`: who published this version.
  final String? publisher;

  /// `dist.unpackedSize` in bytes.
  final int? unpackedSize;
  final String? description;
}

abstract class ShareNet {
  /// Null when no registry answered (offline, blocked, unknown version).
  Future<NpmFacts?> npmFacts(String name, String version);
}

class HttpShareNet implements ShareNet {
  HttpShareNet({HttpClient Function()? client}) : _client = client ?? HttpClient.new;

  final HttpClient Function() _client;

  /// The public registry first, then the npmmirror copy (same tarballs, same
  /// integrity), which answers where the first one is slow.
  static const registries = ['https://registry.npmjs.org', 'https://registry.npmmirror.com'];

  @override
  Future<NpmFacts?> npmFacts(String name, String version) async {
    final path = '${Uri.encodeComponent(name).replaceAll('%40', '@')}/${Uri.encodeComponent(version)}';
    for (final registry in registries) {
      try {
        final json = await _getJson(Uri.parse('$registry/$path'), timeout: const Duration(seconds: 6));
        if (json is! Map) continue;
        final dist = json['dist'];
        final user = json['_npmUser'];
        return NpmFacts(
          integrity: dist is Map && dist['integrity'] is String ? dist['integrity'] as String : null,
          publisher: user is Map && user['name'] is String ? user['name'] as String : null,
          unpackedSize: dist is Map && dist['unpackedSize'] is int ? dist['unpackedSize'] as int : null,
          description: json['description'] is String ? json['description'] as String : null,
        );
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  Future<Object?> _getJson(Uri url, {required Duration timeout}) async =>
      jsonDecode(await _getText(url, timeout: timeout));

  Future<String> _getText(Uri url, {required Duration timeout}) async {
    final http = _client()
      ..connectionTimeout = timeout
      ..userAgent = 'dsh-app';
    try {
      final request = await http.getUrl(url);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(timeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException('HTTP ${response.statusCode}', uri: url);
      }
      return await _read(response, 2 * 1024 * 1024).timeout(timeout);
    } finally {
      http.close(force: true);
    }
  }

  static Future<String> _read(HttpClientResponse response, int limit) async {
    final buffer = StringBuffer();
    await for (final chunk in response.transform(utf8.decoder)) {
      if (buffer.length + chunk.length > limit) throw const HttpException('response too large');
      buffer.write(chunk);
    }
    return buffer.toString();
  }
}

final shareNetProvider = Provider<ShareNet>((ref) => HttpShareNet());
