import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

class OptimizedPickedImage {
  final File file;
  final int originalBytes;
  final int optimizedBytes;

  const OptimizedPickedImage({
    required this.file,
    required this.originalBytes,
    required this.optimizedBytes,
  });

  int get savedPercent {
    if (originalBytes <= 0 || optimizedBytes >= originalBytes) return 0;
    return (((originalBytes - optimizedBytes) / originalBytes) * 100).round();
  }

  String get summaryText {
    final orig = ImageUploadHelper.formatBytes(originalBytes);
    final opt = ImageUploadHelper.formatBytes(optimizedBytes);
    final pct = savedPercent;
    if (pct > 0) {
      return 'Optimized: $orig → $opt (-$pct%)';
    }
    return 'Image ready: $opt';
  }
}

class ImageUploadHelper {
  static final ImagePicker _picker = ImagePicker();
  static const int _targetMaxBytes = 220 * 1024; // ~220 KB target before upload

  static Future<OptimizedPickedImage?> pickAndOptimize(ImageSource source) async {
    final XFile? picked = await _picker.pickImage(
      source: source,
      maxWidth: 1440,
      maxHeight: 1440,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final File rawFile = File(picked.path);
    final Uint8List rawBytes = await rawFile.readAsBytes();
    final int originalSize = rawBytes.length;

    final Uint8List optimizedBytes = await compute(_optimizeBytesIsolate, rawBytes);

    final String tempPath =
        '${Directory.systemTemp.path}${Platform.pathSeparator}parindey_admin_opt_${DateTime.now().microsecondsSinceEpoch}.jpg';
    final File optimizedFile = await File(tempPath).writeAsBytes(optimizedBytes, flush: true);

    return OptimizedPickedImage(
      file: optimizedFile,
      originalBytes: originalSize,
      optimizedBytes: optimizedBytes.length,
    );
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

Uint8List _optimizeBytesIsolate(Uint8List rawBytes) {
  final img.Image? decoded = img.decodeImage(rawBytes);
  if (decoded == null) {
    return rawBytes;
  }

  img.Image working = img.bakeOrientation(decoded);

  const int maxDimension = 1080;
  if (working.width > maxDimension || working.height > maxDimension) {
    if (working.width >= working.height) {
      working = img.copyResize(
        working,
        width: maxDimension,
        interpolation: img.Interpolation.linear,
      );
    } else {
      working = img.copyResize(
        working,
        height: maxDimension,
        interpolation: img.Interpolation.linear,
      );
    }
  }

  Uint8List best = Uint8List.fromList(
    img.encodeJpg(working, quality: 80, chroma: img.JpegChroma.yuv420),
  );
  if (best.length <= ImageUploadHelper._targetMaxBytes) {
    return best;
  }

  for (final q in const [70, 60, 50]) {
    final attempt = Uint8List.fromList(
      img.encodeJpg(working, quality: q, chroma: img.JpegChroma.yuv420),
    );
    best = attempt;
    if (best.length <= ImageUploadHelper._targetMaxBytes) {
      return best;
    }
  }

  if (working.width > 800 || working.height > 800) {
    final smaller = working.width >= working.height
        ? img.copyResize(working, width: 800, interpolation: img.Interpolation.linear)
        : img.copyResize(working, height: 800, interpolation: img.Interpolation.linear);
    final smallerAttempt = Uint8List.fromList(
      img.encodeJpg(smaller, quality: 60, chroma: img.JpegChroma.yuv420),
    );
    if (smallerAttempt.length < best.length) {
      best = smallerAttempt;
    }
  }

  return best;
}
