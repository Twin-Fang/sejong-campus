import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';

const _dotSize = 10.0;

// 이보다 많으면 한 칸이 너무 가늘어 이어진 막대로 보인다
const _maxPieces = 20;
const _maxDots = 10;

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

/// 자리마다 점 하나. 찬 자리는 채운다.
class SeatDots extends StatelessWidget {
  const SeatDots({super.key, required this.count, required this.capacity});

  final int count;
  final int capacity;

  @override
  Widget build(BuildContext context) {
    if (capacity > _maxDots) return const SizedBox.shrink();
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s4,
      children: [
        for (var index = 0; index < capacity; index++)
          Container(
            width: _dotSize,
            height: _dotSize,
            decoration: BoxDecoration(
              color: index < count ? colors.fgNeutral : null,
              border: index < count ? null : Border.all(color: colors.fgSubtle, width: 1.5),
              borderRadius: BorderRadius.circular(AppRadius.r3),
            ),
          ),
      ],
    );
  }
}
