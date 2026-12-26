import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../notice/presentation/notice_labels.dart' show daysLeft;
import '../../domain/entities/club.dart';
import '../club_labels.dart';
import 'club_logo.dart';
import 'club_save_button.dart';

/// 목록의 동아리 한 줄. 모집이 있으면 남은 날을 함께 적는다.
class ClubRow extends StatelessWidget {
  const ClubRow(this.club, {super.key});

  final ClubSummary club;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final recruit = club.recruit;
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => context.push('/clubs/${club.id}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
              child: Row(
                spacing: AppSpace.s14,
                children: [
                  ClubLogo(name: club.name, logo: club.logo),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(club.name, style: textTheme.titleLarge),
                        Text([club.activity, ?club.room].join(' · '), style: textTheme.bodyMedium),
                        if (recruit != null && (recruit.endsOn != null || recruit.status == RecruitStatus.upcoming))
                          Text(
                            [
                              recruitLabel(recruit),
                              if (recruit.status == RecruitStatus.open &&
                                  recruit.endsTime != null &&
                                  daysLeft(recruit.lastDay!) > 0)
                                '${recruitEnd(recruit.endsOn!, recruit.endsTime)}까지',
                            ].join(' · '),
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: AppFont.bold,
                              color: isClosingSoon(recruit) ? context.colors.fgBrand : context.colors.fgNeutral,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ClubSaveButton(clubId: club.id),
      ],
    );
  }
}
