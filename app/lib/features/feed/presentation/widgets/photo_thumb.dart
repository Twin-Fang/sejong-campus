import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_radius.dart';
import '../../domain/entities/feed_post.dart';
import '../photo_tools.dart';

/// 고른 사진의 작은 칸. 자른 자리를 반영한다.
class PhotoThumb extends StatelessWidget {
  const PhotoThumb(
    this.photo, {
    super.key,
    required this.ratio,
    required this.size,
    this.height,
    this.radius = AppRadius.r3,
  });

  final PhotoDraft photo;
  final FeedRatio ratio;

  /// 칸의 폭. [height]가 없으면 정사각형이다.
  final double size;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final crop = photo.crop ?? centerCrop(photo.aspect, ratio.value);
    // 자른 자리가 칸에 꽉 차게 사진 전체의 크기를 정한다
    final box = Size(size, this.height ?? size);
    final scale = max(box.width / (photo.aspect * crop.width), box.height / crop.height);
    final width = photo.aspect * scale, height = scale;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.fromSize(
        size: box,
        child: Stack(
          children: [
            Positioned(
              left: box.width / 2 - crop.center.dx * width,
              top: box.height / 2 - crop.center.dy * height,
              width: width,
              height: height,
              child: Image.memory(
                photo.bytes,
                fit: BoxFit.fill,
                cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
                gaplessPlayback: true,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
