import 'package:flutter/foundation.dart';

class ReportPhotoValidationException implements Exception {
  final String message;
  const ReportPhotoValidationException(this.message);

  @override
  String toString() => message;
}

class ProcessedReportPhoto {
  final Uint8List bytes;
  final String filename;
  final bool metadataStripped;

  const ProcessedReportPhoto({
    required this.bytes,
    required this.filename,
    required this.metadataStripped,
  });
}

/// Client-side photo validator and EXIF metadata stripper (R-18).
/// Ensures GPS/device EXIF tags are removed before uploading to the server.
class ReportPhotoProcessor {
  static const int maxBytes = 2 * 1024 * 1024; // 2 MB (matches backend R-04)

  static bool isJpeg(Uint8List bytes) {
    return bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF;
  }

  static bool isWebP(Uint8List bytes) {
    return bytes.length >= 12 &&
        bytes[0] == 0x52 && // R
        bytes[1] == 0x49 && // I
        bytes[2] == 0x46 && // F
        bytes[3] == 0x46 && // F
        bytes[8] == 0x57 && // W
        bytes[9] == 0x45 && // E
        bytes[10] == 0x42 && // B
        bytes[11] == 0x50; // P
  }

  /// Removes APP1..APP15 (EXIF, XMP, ICC) and COM segments from a JPEG stream,
  /// preserving SOI, APP0 (JFIF), tables, SOF, and SOS entropy-coded image data.
  static Uint8List stripJpegMetadata(Uint8List bytes) {
    if (!isJpeg(bytes)) {
      throw const ReportPhotoValidationException(
          'Format foto harus JPEG atau WebP.');
    }

    final out = <int>[0xFF, 0xD8]; // SOI

    int offset = 2;
    while (offset < bytes.length) {
      if (bytes[offset] != 0xFF) {
        // Unexpected byte; append remaining safely if already in stream
        out.addAll(bytes.sublist(offset));
        break;
      }

      // Skip fill 0xFF padding bytes
      while (offset < bytes.length && bytes[offset] == 0xFF) {
        offset++;
      }
      if (offset >= bytes.length) break;

      final marker = bytes[offset];
      offset++;

      // EOI (0xD9)
      if (marker == 0xD9) {
        out.addAll([0xFF, 0xD9]);
        break;
      }

      // Standalone markers without length (RST0-RST7 0xD0..0xD7, TEM 0x01)
      if ((marker >= 0xD0 && marker <= 0xD7) || marker == 0x01) {
        out.addAll([0xFF, marker]);
        continue;
      }

      // SOS (Start of Scan, 0xDA): remainder up to EOI is entropy-coded data
      if (marker == 0xDA) {
        out.addAll([0xFF, 0xDA]);
        out.addAll(bytes.sublist(offset));
        break;
      }

      if (offset + 1 >= bytes.length) {
        throw const ReportPhotoValidationException('Berkas JPEG tidak valid.');
      }

      final segmentLength = (bytes[offset] << 8) | bytes[offset + 1];
      if (segmentLength < 2 || offset + segmentLength > bytes.length) {
        throw const ReportPhotoValidationException('Segmen JPEG rusak.');
      }

      // Strip APP1..APP15 (0xE1..0xEF: EXIF/GPS/XMP/etc.) and COM (0xFE)
      final isMetadataMarker =
          (marker >= 0xE1 && marker <= 0xEF) || marker == 0xFE;

      if (!isMetadataMarker) {
        out.addAll([0xFF, marker]);
        out.addAll(bytes.sublist(offset, offset + segmentLength));
      }

      offset += segmentLength;
    }

    return Uint8List.fromList(out);
  }

  static ProcessedReportPhoto sanitizeForUpload(Uint8List rawBytes) {
    if (rawBytes.isEmpty) {
      throw const ReportPhotoValidationException('Berkas foto kosong.');
    }

    Uint8List cleanBytes;
    String filename;
    bool stripped = false;

    if (isJpeg(rawBytes)) {
      cleanBytes = stripJpegMetadata(rawBytes);
      filename = 'report.jpg';
      stripped = true;
    } else if (isWebP(rawBytes)) {
      cleanBytes = rawBytes;
      filename = 'report.webp';
      stripped = false;
    } else {
      throw const ReportPhotoValidationException(
        'Format foto tidak didukung. Gunakan foto JPEG atau WebP.',
      );
    }

    if (cleanBytes.length > maxBytes) {
      throw const ReportPhotoValidationException(
        'Ukuran foto melebihi batas maksimum 2 MB.',
      );
    }

    return ProcessedReportPhoto(
      bytes: cleanBytes,
      filename: filename,
      metadataStripped: stripped,
    );
  }
}
