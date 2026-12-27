import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../club/presentation/widgets/club_logo.dart';
import '../../../club/presentation/widgets/club_parts.dart';
import '../../../official/domain/entities/official.dart';
import '../../../official/presentation/official_labels.dart';
import '../../../official/presentation/widgets/official_logo.dart';
import '../../../official/presentation/widgets/uploaded_by.dart';
import '../../domain/entities/student_news.dart';
import '../student_news_labels.dart';

/// 소식의 종류, 제목, 때와 장소, 올린 이름, 내용. 내용은 글자로만 보인다. [trailing]은 제목 옆의 버튼이다.
class NewsBody extends StatelessWidget {
  const NewsBody({super.key, required this.content, required this.host, this.uploader, this.trailing});

  final StudentNewsContent content;
  final StudentNewsHost host;

  /// 내가 올린 소식에서만 보이는, 단체의 이름으로 실제로 올린 학생.
  final Uploader? uploader;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme, brand = context.colors.fgBrand;
    final (:club, :group, :member) = host;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          content.kind.label,
          style: textTheme.bodyMedium?.copyWith(color: brand, fontWeight: AppFont.bold),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Semantics(header: true, child: Text(keepWords(content.title), style: textTheme.headlineMedium)),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: AppSpace.s8),
        ClubFact('언제', periodText(content)),
        if (leftText(content) case final left?)
          // 이름과 값 줄([ClubFact])의 값 자리에 맞춘다
          Row(
            spacing: AppSpace.s12,
            children: [
              const Spacer(flex: 2),
              Expanded(
                flex: 5,
                child: Text(
                  left,
                  style: textTheme.bodyMedium?.copyWith(color: brand, fontWeight: AppFont.bold),
                ),
              ),
            ],
          ),
        ClubFact('어디서', content.place),
        const Divider(),
        ClubTapRow(
          title: hostName(host),
          about: hostRole(host),
          lead: club != null
              ? ClubLogo(
                  name: club.name,
                  logo: club.logoUrl == null ? null : (id: club.id, url: club.logoUrl!),
                  size: 44,
                )
              : group != null
              ? OfficialLogo(name: group.name, url: group.logoUrl, size: 44)
              : member != null
              ? AvatarImage(member.avatar, size: 44)
              : null,
          mark: group == null ? null : const OfficialMark(size: 18),
          onTap: club != null
              ? () => context.push('/clubs/${club.id}')
              : group != null
              ? () => context.push(accountPath(group.id))
              : null,
        ),
        UploadedBy(uploader),
        const Divider(),
        const SizedBox(height: AppSpace.s12),
        Text(keepWords(content.description), style: textTheme.bodyLarge),
      ],
    );
  }
}
