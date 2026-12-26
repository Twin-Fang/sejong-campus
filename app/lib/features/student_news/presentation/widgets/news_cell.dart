import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../official/presentation/widgets/official_logo.dart';
import '../../domain/entities/student_news.dart';
import '../student_news_labels.dart';
import 'news_poster.dart';

const _railWidth = 148.0;

/// 목록과 홈의 포스터 하나. 폭은 부모가 정한다.
class NewsCell extends StatelessWidget {
  const NewsCell(this.news, {super.key});

  final StudentNews news;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme, content = news.content;
    final isNow = content.hasStarted && !content.hasEnded;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push('/student-news/${news.id}'),
          borderRadius: BorderRadius.circular(AppRadius.r3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NewsPoster(posterPath(news.id, content.posterIds.first)),
              const SizedBox(height: AppSpace.s10),
              Text(
                shortText(content),
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: AppFont.bold,
                  color: isNow ? context.colors.fgBrand : context.colors.fgMuted,
                ),
              ),
              Text(
                keepWords(content.title),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
              ),
              if (news.host.group case final group?)
                Row(
                  spacing: AppSpace.s6,
                  children: [
                    OfficialLogo(name: group.name, url: group.logoUrl, size: 20),
                    Flexible(child: OfficialName(keepWords(group.name), style: textTheme.bodyMedium, markSize: 14)),
                  ],
                )
              else
                Text(
                  keepWords(hostName(news.host)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 옆으로 넘기는 포스터 줄. 홈과 동아리 화면에 둔다. [padding]은 양옆의 여백이다.
class NewsRail extends StatelessWidget {
  const NewsRail(this.list, {super.key, this.padding = AppSpace.s20});

  final List<StudentNews> list;
  final double padding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: padding),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s12,
      children: [for (final news in list) SizedBox(width: _railWidth, child: NewsCell(news))],
    ),
  );
}

/// 두 칸으로 늘어놓은 포스터. 글의 길이가 달라도 줄마다 높이를 맞춘다.
class NewsGrid extends StatelessWidget {
  const NewsGrid(this.list, {super.key});

  final List<StudentNews> list;

  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpace.s24,
    children: [
      for (var i = 0; i < list.length; i += 2)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s14,
          children: [
            Expanded(child: NewsCell(list[i])),
            Expanded(child: i + 1 < list.length ? NewsCell(list[i + 1]) : const SizedBox.shrink()),
          ],
        ),
    ],
  );
}
