import 'package:flutter/material.dart';

import '../../../../core/theme/app_radius.dart';
import '../../domain/entities/feed_post.dart';
import '../photo_tools.dart';

/// 고른 사진의 작은 네모. 자른 자리를 반영한다.
class PhotoThumb extends StatelessWidget {
  const PhotoThumb(this.photo, {super.key, required this.ratio, required this.size});

  final PhotoDraft photo;
  final FeedRatio ratio;
  final double size;

  @override
  Widget build(BuildContext context) {
    final crop = photo.crop ?? centerCrop(photo.aspect, ratio.value);
    // 자른 자리의 짧은 쪽이 칸에 꽉 차게 사진 전체의 크기를 정한다
    final shown = Size(photo.aspect * crop.width, crop.height);
    final scale = size / shown.shortestSide;
    final width = photo.aspect * scale, height = scale;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.r3),
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Positioned(
              left: size / 2 - crop.center.dx * width,
              top: size / 2 - crop.center.dy * height,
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
