import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';

/// 채팅에 보이는 크기.
const emoticonMessageSize = 150.0;

/// 이모티콘 그림. 받기 전에도 자리를 차지한다. [label]이 없으면 화면 낭독기가 읽지 않는다.
class EmoticonImage extends StatelessWidget {
  const EmoticonImage(this.url, {super.key, required this.size, this.label});

  final String? url;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    return SizedBox.square(
      dimension: size,
      child: url == null
          ? null
          : Image.network(
              url,
              fit: BoxFit.contain,
              // 원본 크기로 풀면 메모리를 많이 쓴다
              cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
              gaplessPlayback: true,
              semanticLabel: label,
              excludeFromSemantics: label == null,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
    );
  }
}

/// 묶음의 대표 그림. 투명 바탕이라 옅은 칸 위에 둔다. 이름은 옆에 적혀 있어 따로 읽지 않는다.
class EmoticonCover extends StatelessWidget {
  const EmoticonCover(this.url, {super.key, required this.size});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: context.colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r4)),
    child: EmoticonImage(url, size: size * .72),
  );
}
