import 'dart:math';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/widgets/notice_toast.dart';
import '../../../core/widgets/pick_photos.dart';

/// 올리는 사진의 긴 쪽.
const _maxSide = 2048;

// 잘라 낸 뒤에도 _maxSide가 남게 넉넉히 푼다
const _decodeSide = 4096;

// 비율만 알면 돼서 작게 푼다
const _probeSide = 512;

const _channel = MethodChannel('sejongcampus/photo');

/// 고른 사진. [aspect]는 가로 ÷ 세로다.
class PhotoDraft {
  const PhotoDraft({required this.bytes, required this.aspect, this.crop});

  final Uint8List bytes;
  final double aspect;

  /// 남길 자리. 사진의 폭과 높이를 1로 본다. 손대지 않았으면 null이고 가운데를 남긴다.
  final Rect? crop;

  PhotoDraft withCrop(Rect? crop) => PhotoDraft(bytes: bytes, aspect: aspect, crop: crop);
}

/// 기기에서 사진을 골라 읽는다. 고르지 않았거나 열지 못했으면 비어 있다.
Future<List<PhotoDraft>> pickPhotoDrafts(BuildContext context, {required int max}) async {
  try {
    final List<PlatformFile> picked = max == 1 ? [?await pickPhoto()] : await pickPhotos();
    if (picked.length > max && context.mounted) showNotice(context, '앞에서부터 $max장만 넣었어요.', kind: NoticeKind.info);
    return [for (final file in picked.take(max)) await _read(await file.readAsBytes())];
  } on Exception {
    // 고르는 창을 열지 못했거나 사진이 깨졌다
    if (context.mounted) showErrorNotice(context, '사진을 가져오지 못했어요. 다른 사진을 골라 주세요.');
    return const [];
  }
}

Future<PhotoDraft> _read(Uint8List bytes) async {
  final image = await decodePhoto(bytes, _probeSide);
  final aspect = image.width / image.height;
  image.dispose();
  return PhotoDraft(bytes: bytes, aspect: aspect);
}

/// 가운데를 [ratio]로 남기는 자리.
Rect centerCrop(double aspect, double ratio) =>
    Rect.fromCenter(center: const Offset(.5, .5), width: min(1, ratio / aspect), height: min(1, aspect / ratio));

/// 남길 자리만 잘라 줄인 JPG. 새로 그려서 위치 정보가 남지 않는다. [ratio]가 null이면 자르지 않는다. [maxSide]는 올리는 사진의 긴 쪽이다.
Future<Uint8List> renderPhoto(PhotoDraft photo, double? ratio, {int maxSide = _maxSide}) async {
  final image = await decodePhoto(photo.bytes, _decodeSide);
  final crop = photo.crop ?? (ratio == null ? const Rect.fromLTWH(0, 0, 1, 1) : centerCrop(photo.aspect, ratio));
  final from = Rect.fromLTRB(
    crop.left * image.width,
    crop.top * image.height,
    crop.right * image.width,
    crop.bottom * image.height,
  );
  final scale = min(1, maxSide / from.longestSide);
  final width = (from.width * scale).round(), height = (from.height * scale).round();
  final recorder = ui.PictureRecorder();
  final to = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  ui.Canvas(recorder)
    // JPG에는 투명한 곳이 없다
    ..drawColor(const Color(0xFFFFFFFF), BlendMode.src)
    ..drawImageRect(image, from, to, Paint()..filterQuality = FilterQuality.medium);
  final picture = recorder.endRecording();
  final result = await picture.toImage(width, height);
  picture.dispose();
  image.dispose();
  final png = await result.toByteData(format: ui.ImageByteFormat.png);
  result.dispose();
  // dart:ui는 PNG로만 내보내 사진이 몇 MB가 된다. 기기의 JPG 변환을 쓴다
  return (await _channel.invokeMethod<Uint8List>('toJpeg', png!.buffer.asUint8List()))!;
}

/// 긴 쪽이 [side]를 넘지 않게 푼다.
Future<ui.Image> decodePhoto(Uint8List bytes, int side) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (width, height) {
      final scale = min(1, side / max(width, height));
      return ui.TargetImageSize(width: (width * scale).round(), height: (height * scale).round());
    },
  );
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

final _exifTime = RegExp(r'(\d{4}):(\d\d):(\d\d) (\d\d):(\d\d):(\d\d)\x00');

/// 사진을 찍은 때. 사진에 적혀 있지 않으면 null이다.
DateTime? takenAt(Uint8List bytes) {
  // 사진 정보는 파일의 앞에 있고, 고친 때 다음에 찍은 때가 적힌다
  final head = String.fromCharCodes(bytes, 0, min(bytes.length, 65536));
  final parts = _exifTime
      .allMatches(head)
      .lastOrNull
      ?.groups([1, 2, 3, 4, 5, 6])
      .map((part) => int.parse(part!))
      .toList();
  return parts == null || parts[0] == 0 ? null : DateTime(parts[0], parts[1], parts[2], parts[3], parts[4], parts[5]);
}
