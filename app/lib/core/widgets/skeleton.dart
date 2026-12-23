import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

/// 불러오는 동안 글이 들어갈 자리를 채우는 덩어리.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width = double.infinity, this.height = 16, this.radius = AppRadius.r2});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: context.colors.bgNeutralWeak, borderRadius: BorderRadius.circular(radius)),
    );
  }
}
