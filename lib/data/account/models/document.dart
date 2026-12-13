/// Files the API wraps in JSON with a base64 body: subscription receipts,
/// terms PDFs, badge logos, assets (docs/api.md §5.2, §5.6).
library;

import 'dart:convert';
import 'dart:typed_data';

import '../../../core/json.dart';

/// `{ id, filename, mimeType, translations: { id, locale, content } }`, or
/// `{ id, filename, mimeType, content }` for assets.
final class EncodedDocument {
  const EncodedDocument({
    required this.content,
    this.id,
    this.filename,
    this.mimeType,
    this.locale,
  });

  factory EncodedDocument.fromJson(Json json) {
    final translations = json.obj('translations');
    final content = translations?.str('content') ?? json.str('content');
    if (content == null || content.isEmpty) {
      throw const FormatException('document without content');
    }
    return EncodedDocument(
      content: content,
      id: json.str('id'),
      filename: json.str('filename'),
      mimeType: json.str('mimeType'),
      locale: translations?.str('locale'),
    );
  }

  /// Base64.
  final String content;
  final String? id;
  final String? filename;
  final String? mimeType;
  final String? locale;

  /// The decoded bytes. Throws [FormatException] on invalid base64.
  Uint8List bytes() => base64.decode(base64.normalize(content.replaceAll(RegExp(r'\s'), '')));

  /// Whether the bytes are a PDF (`%PDF-`), as velov-plus checks receipts.
  bool get isPdf {
    try {
      final b = bytes();
      return b.length >= 5 && ascii.decode(b.sublist(0, 5), allowInvalid: true) == '%PDF-';
    } on FormatException {
      return false;
    }
  }
}
