import 'dart:math';

/// 무작위 UUID(버전 4).
String newId() {
  final random = Random.secure();
  final bytes = [for (var index = 0; index < 16; index++) random.nextInt(256)];
  bytes[6] = bytes[6] & 0x0f | 0x40;
  bytes[8] = bytes[8] & 0x3f | 0x80;
  final hex = [for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0')].join();
  return [
    for (final (start, end) in const [(0, 8), (8, 12), (12, 16), (16, 20), (20, 32)]) hex.substring(start, end),
  ].join('-');
}
