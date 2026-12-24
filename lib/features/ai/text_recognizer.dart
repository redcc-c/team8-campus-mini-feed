import 'package:flutter/services.dart';

class OcrResult {
  const OcrResult({
    required this.text,
    required this.lines,
    required this.inferenceMs,
    required this.width,
    required this.height,
  });

  factory OcrResult.fromMap(Map<Object?, Object?> map) => OcrResult(
    text: map['text']! as String,
    lines: map['lines']! as int,
    inferenceMs: (map['inferenceMs']! as num).toDouble(),
    width: map['width']! as int,
    height: map['height']! as int,
  );

  final String text;
  final int lines;

  /// Recognition only; decoding the photo file is not included.
  final double inferenceMs;
  final int width;
  final int height;
}

class OcrException implements Exception {
  const OcrException(this.code, [this.message]);

  /// `BAD_IMAGE`, `OCR_FAILED`, or `MISSING` where the platform has no OCR.
  final String code;
  final String? message;

  @override
  String toString() => 'OcrException($code, $message)';
}

abstract interface class TextRecognizer {
  /// Reads the text in the image file at [path].
  Future<OcrResult> recognize(String path);
}

/// ML Kit Text Recognition v2 with the bundled Korean model. The photo is
/// processed on the device and no network is needed.
class MlKitTextRecognizer implements TextRecognizer {
  const MlKitTextRecognizer();

  static const _channel = MethodChannel('campus_mini_feed/text_recognition');

  @override
  Future<OcrResult> recognize(String path) async {
    try {
      final map = await _channel.invokeMethod<Map<Object?, Object?>>(
        'recognize',
        {'path': path},
      );
      if (map == null) throw const OcrException('OCR_FAILED');
      return OcrResult.fromMap(map);
    } on PlatformException catch (error) {
      throw OcrException(error.code, error.message);
    } on MissingPluginException catch (error) {
      throw OcrException('MISSING', error.message);
    }
  }
}
