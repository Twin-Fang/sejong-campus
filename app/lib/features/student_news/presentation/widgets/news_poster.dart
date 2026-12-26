import 'package:flutter/material.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../feed/presentation/widgets/feed_photo.dart';

/// 포스터의 가로와 세로. 다른 비율로 올린 그림은 이 자리에 맞춰 채운다.
const posterRatio = 5 / 7;

/// 볼 수 있는 학생만 받는 포스터 한 장. [path]는 받는 주소다.
class NewsPoster extends StatelessWidget {
  const NewsPoster(this.path, {super.key, this.label = '', this.radius = AppRadius.r3});

  final String path;

  /// 화면 낭독기가 읽는 이름. 옆에 제목이 있으면 비워 둔다.
  final String label;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: AspectRatio(
      aspectRatio: posterRatio,
      child: FeedPhoto(path, label: label, small: true),
    ),
  );
}
