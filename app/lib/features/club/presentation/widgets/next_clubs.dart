import 'package:flutter/material.dart';

import '../../../me/presentation/widgets/related.dart';
import '../../domain/entities/club.dart';
import 'club_row.dart';

const _max = 3;

/// 동아리 소개 끝에서 같은 분과의 다른 동아리로 이어 준다. 모집하는 곳이 먼저다.
class NextClubs extends StatelessWidget {
  const NextClubs({super.key, required this.club, required this.clubs});

  final ClubSummary club;

  /// 모든 동아리. 아직 받지 못했으면 비어 있다.
  final List<ClubSummary> clubs;

  @override
  Widget build(BuildContext context) {
    final (:dated, :anytime, :upcoming, :others) = byRecruit(
      clubs.where((it) => it.division == club.division && it.id != club.id),
    );
    final next = [...dated, ...anytime, ...upcoming, ...others].take(_max);
    if (next.isEmpty) return const SizedBox.shrink();
    return Related(title: '${club.division.label}분과의 다른 동아리', children: [for (final it in next) ClubRow(it)]);
  }
}
