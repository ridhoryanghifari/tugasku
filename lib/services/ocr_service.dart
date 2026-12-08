import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../core/utils/ocr_layout.dart';

/// Hasil pindai: baris tabel yang sudah digabung, dan baris mentah sebagai cadangan.
class OcrOutput {
  const OcrOutput({required this.rows, required this.lines});
  final List<String> rows;
  final List<String> lines;
  bool get isEmpty => lines.isEmpty;
}

/// OCR di perangkat (offline) memakai Google ML Kit.
class OcrService {
  /// ML Kit hanya tersedia di Android dan iOS.
  static bool get isSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  TextRecognizer? _recognizer;

  Future<OcrOutput> read(String imagePath) async {
    if (!isSupported) {
      throw UnsupportedError('OCR hanya tersedia di Android dan iOS');
    }
    final recognizer = _recognizer ??= TextRecognizer(script: TextRecognitionScript.latin);
    final result = await recognizer
        .processImage(InputImage.fromFilePath(imagePath))
        .timeout(const Duration(seconds: 60));

    final lines = <OcrLine>[
      for (final block in result.blocks)
        for (final l in block.lines)
          OcrLine(
            l.text,
            left: l.boundingBox.left,
            top: l.boundingBox.top,
            right: l.boundingBox.right,
            bottom: l.boundingBox.bottom,
          ),
    ];
    return OcrOutput(rows: OcrLayout.toRows(lines), lines: OcrLayout.toLines(lines));
  }

  void dispose() {
    final r = _recognizer;
    _recognizer = null;
    // Abaikan error saat menutup (mis. di platform tanpa plugin ML Kit).
    r?.close().catchError((_) {});
  }
}
