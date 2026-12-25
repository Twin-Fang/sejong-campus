import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/widgets/app_svg.dart';
import '../../../me/presentation/widgets/related.dart';
import '../../domain/entities/notice.dart';
import '../notice_labels.dart';

const _soonDays = 3;

/// 공지 끝에서 질문과 비슷한 공지로 이어 준다.
class NextNotices extends StatelessWidget {
  const NextNotices({super.key, required this.notice, required this.similar});

  final Notice notice;

  /// 아직 받지 못했으면 비어 있다.
  final List<Notice> similar;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Related(
        children: [
          RelatedRow(
            leading: AppSvg('assets/icons/search.svg', height: 24, color: context.colors.fgBrand),
            title: '이 공지로 질문하기',
            trailing: const RelatedArrow(),
            onTap: () =>
                context.push('${Uri(path: '/search', queryParameters: {'q': "'${notice.title}' 공지에 대해 알려 줘"})}'),
          ),
        ],
      ),
      if (similar.isNotEmpty)
        Related(
          title: '비슷한 공지',
          top: 0,
          children: [
            for (final it in similar)
              RelatedRow(
                title: it.title,
                note: it.organization,
                trailing: it.applyEnd == null ? null : _Left(it.applyEnd!),
                onTap: () => context.push('/notices/${it.id}'),
              ),
          ],
        ),
    ],
  );
}

class _Left extends StatelessWidget {
  const _Left(this.applyEnd);

  final DateTime applyEnd;

  @override
  Widget build(BuildContext context) {
    final isSoon = daysLeft(applyEnd) <= _soonDays;
    return Text(
      leftLabel(applyEnd),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: isSoon ? context.colors.fgBrand : context.colors.fgSubtle,
        fontWeight: isSoon ? AppFont.bold : null,
      ),
    );
  }
}
