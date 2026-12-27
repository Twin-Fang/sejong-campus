import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';

// 이보다 많으면 한 칸이 너무 가늘어 이어진 막대로 보인다
const _maxPieces = 20;

/// 목표 인원만큼 나눈 막대. 모인 만큼 채운다.
class PeopleBar extends StatelessWidget {
  const PeopleBar({super.key, required this.count, required this.capacity, this.height = AppSpace.s8});

  final int count;
  final int capacity;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: '$capacity명 중 $count명',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: SizedBox(
          height: height,
          child: capacity > _maxPieces
              ? LinearProgressIndicator(
                  value: count / capacity,
                  color: colors.fgNeutral,
                  backgroundColor: colors.bgNeutralWeak,
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 3,
                  children: [
                    for (var index = 0; index < capacity; index++)
                      Expanded(child: ColoredBox(color: index < count ? colors.fgNeutral : colors.bgNeutralWeak)),
                  ],
                ),
        ),
      ),
    );
  }
}
