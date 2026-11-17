import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import '../domain/pdf_statement.dart';

/// Texte d'un PDF, extrait sur l'appareil par PDFium (`pdfrx`, D-32) : un
/// caractère par boîte, page par page ; `null` si le fichier n'est pas un
/// PDF lisible. Aucun texte : un scan ou une photo.
Future<({List<PdfGlyph> glyphs, int pages})?> extractPdfGlyphs(
  Uint8List bytes,
) async {
  await pdfrxFlutterInitialize();
  PdfDocument? document;
  try {
    document = await PdfDocument.openData(bytes, sourceName: 'import');
    final glyphs = <PdfGlyph>[];
    for (final page in document.pages) {
      final text = await page.loadText();
      if (text == null) continue;
      final chars = text.fullText;
      for (var i = 0; i < chars.length && i < text.charRects.length; i++) {
        final r = text.charRects[i];
        glyphs.add(
          PdfGlyph(
            chars[i],
            page: page.pageNumber,
            left: r.left,
            right: r.right,
            top: r.top,
            bottom: r.bottom,
          ),
        );
      }
    }
    return (glyphs: glyphs, pages: document.pages.length);
  } on Object {
    return null;
  } finally {
    await document?.dispose();
  }
}
