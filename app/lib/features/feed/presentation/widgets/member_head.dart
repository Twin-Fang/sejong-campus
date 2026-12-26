import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/feed_member.dart';
import '../../domain/entities/feed_post.dart';
import '../feed_labels.dart';
import 'author_face.dart';

/// 캐릭터나 로고, 이름, 그 아래 한 줄. 누르면 프로필이 열린다. 스토리처럼 어두운 화면에서는 [color]로 글자를 밝힌다.
class MemberHead extends StatelessWidget {
  const MemberHead({
    super.key,
    required this.member,
    required this.about,
    this.name,
    this.audience = FeedAudience.all,
    this.color,
  });

  final FeedMember member;

  /// 없으면 학생의 이름이다.
  final String? name;
  final String about;

  /// 친구에게만 보이면 [about] 뒤에 표시한다.
  final FeedAudience audience;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final small = textTheme.labelSmall?.copyWith(color: color ?? colors.fgSubtle);
    final only = color ?? colors.fgMuted;
    final nameStyle = textTheme.bodyLarge?.copyWith(
      fontSize: AppFont.s15,
      height: 1.3,
      fontWeight: AppFont.bold,
      color: color,
    );
    return MergeSemantics(
      child: Semantics(
        link: true,
        child: InkWell(
          onTap: () => context.push(authorPath(member)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                AuthorFace(member, size: AppSize.avatarHeader),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      name == null
                          ? AuthorName(member, style: nameStyle)
                          : Text(name!, maxLines: 1, overflow: TextOverflow.ellipsis, style: nameStyle),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(about, style: small),
                          if (audience == FeedAudience.friends) ...[
                            Text(' · ', style: small),
                            LineIcon(peoplePath, size: 15, color: only, strokeWidth: 2.2),
                            const SizedBox(width: AppSpace.s2),
                            Text(
                              audience.label,
                              style: small?.copyWith(color: only, fontWeight: AppFont.semibold),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
