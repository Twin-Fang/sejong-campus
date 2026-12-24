import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/appear.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/widgets/category_icon.dart';
import '../../../notice/presentation/widgets/interest_rays.dart';

/// 첫 소개와 로그인 전 화면에서 보여 주는 예시. 진짜 자료가 아니다.
class NoticePreview extends StatelessWidget {
  const NoticePreview({super.key});

  @override
  Widget build(BuildContext context) =>
      const _Rows([('국가장학금 2차 신청', '3일 남았어요'), ('교내 해커톤 참가자 모집', '5일 남았어요'), ('겨울방학 어학 특강', '일주일 남았어요')]);
}

class MePreview extends StatelessWidget {
  const MePreview({super.key});

  @override
  Widget build(BuildContext context) =>
      const _Rows([('지금 지원할 수 있는 공지', '4건'), ('다음 수업', '오후 1:30'), ('졸업까지 남은 학점', '27학점')]);
}

class AlarmPreview extends StatelessWidget {
  const AlarmPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Appear(
      child: _Card(
        child: Row(
          spacing: AppSpace.s12,
          children: [
            const AvatarImage(Avatar.gate, size: AppSpace.s40),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('내일 마감이에요', style: textTheme.bodyLarge),
                  Text('저장한 국가장학금 2차 신청', style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AskPreview extends StatelessWidget {
  const AskPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s16,
      children: [
        Appear(
          child: Align(
            alignment: Alignment.centerRight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.bgNeutralWeak,
                borderRadius: BorderRadius.circular(AppRadius.bubble),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                child: Text('이번 주에 마감하는 장학금 알려줘', style: textTheme.bodyLarge),
              ),
            ),
          ),
        ),
        Appear(order: 5, child: Text(keepWords('국가장학금 2차 신청이 금요일 오후 6시에 마감돼요.'), style: textTheme.bodyLarge)),
        Appear(
          order: 9,
          child: _Card(
            child: Row(
              spacing: AppSpace.s12,
              children: [
                LineIcon(NoticeCategory.scholarship.iconPath),
                Expanded(child: Text('출처: 국가장학금 2차 신청 안내', style: textTheme.bodyMedium)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class KnowledgePreview extends StatelessWidget {
  const KnowledgePreview({super.key});

  @override
  Widget build(BuildContext context) => const InterestRays(
    categories: [
      NoticeCategory.scholarship,
      NoticeCategory.research,
      NoticeCategory.startup,
      NoticeCategory.academic,
      NoticeCategory.club,
    ],
  );
}

class _Rows extends StatelessWidget {
  const _Rows(this.rows);

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      spacing: AppSpace.s10,
      children: [
        for (final (index, (label, value)) in rows.indexed)
          Appear(
            order: index * 2,
            child: _Card(
              child: Row(
                spacing: AppSpace.s12,
                children: [
                  Expanded(child: Text(label, style: textTheme.bodyLarge)),
                  Text(value, style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.bgFloating,
      border: Border.all(color: context.colors.strokeWeak),
      borderRadius: BorderRadius.circular(AppRadius.r4),
    ),
    child: Padding(padding: const EdgeInsets.all(AppSpace.s16), child: child),
  );
}
