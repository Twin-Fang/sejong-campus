import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';

/// 운영진이 보는 모집 글.
class ClubRecruitsPage extends StatelessWidget {
  const ClubRecruitsPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => ClubMemberView(
    title: '모집과 지원서',
    what: '동아리를',
    provider: managedClubProvider(id),
    builder: (club, mine) => [
      _PostList(club: club, type: ClubPostType.recruit, isLeader: mine.gradeIn(id) != ClubGrade.staff),
    ],
  );
}

/// 누구나 보는 소개와 소식.
class ClubPublicPage extends StatelessWidget {
  const ClubPublicPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => ClubMemberView(
    title: '소개와 소식',
    what: '동아리를',
    provider: managedClubProvider(id),
    builder: (club, _) => [
      const ClubHeading('소개'),
      ClubNote(club.basics.summary ?? '한 줄 소개를 적으면 동아리 목록에 보여요.'),
      ClubButtons([
        ('소개 고치기', () => context.push('/clubs/$id/manage/introduction')),
        ('학생이 보는 화면', () => context.push('/clubs/$id')),
      ]),
      const ClubHeading('소식'),
      _PostList(club: club, type: ClubPostType.news),
    ],
  );
}

class _PostList extends ConsumerWidget {
  const _PostList({required this.club, required this.type, this.isLeader = true});

  final Club club;
  final ClubPostType type;

  /// 모집 글은 회장과 부회장만 쓰고 지운다.
  final bool isLeader;

  Future<void> _delete(BuildContext context, WidgetRef ref, ClubPost post) async {
    if (!await showConfirmDialog(context, title: '이 글을 지울까요?', message: '지우면 되돌릴 수 없어요.', confirmLabel: '지우기')) return;
    if (!context.mounted) return;
    final repository = ref.read(clubRepositoryProvider);
    if (!await attempt(context, () => repository.deletePost(club.basics.id, post.id)) || !context.mounted) return;
    showNotice(context, '글을 지웠어요');
    refreshClub(ref, club.basics.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = '/clubs/${club.basics.id}/manage';
    final posts = club.posts.where((it) => it.type == type);
    final (empty, write) = switch (type) {
      ClubPostType.recruit => ('모집 글을 올리면 동아리 목록 맨 위에 보여요.', '모집 글 쓰기'),
      ClubPostType.news => ('공연, 전시, 행사를 알려 보세요.', '소식 쓰기'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (posts.isEmpty) ClubNote(empty),
        for (final post in posts) ...[
          ClubTapRow(
            title: post.title,
            about: [
              if (post.recruit case final recruit?)
                '${recruitLabel(recruit)} · ${post.applyType!.label}'
              else
                '${monthDay(post.createdAt)}에 올렸어요',
              if (post.hidden) '지금은 부원에게 보이지 않아요.',
            ].join('\n'),
            onTap: null,
          ),
          ClubButtons([
            if (post.applyType == ClubApplyType.inApp) ('지원서 보기', () => context.push('$base/recruits/${post.id}')),
            ('고치기', () => context.push('$base/posts/${post.id}')),
            if (isLeader) ('지우기', () => _delete(context, ref, post)),
          ]),
        ],
        if (isLeader)
          ClubButtons([(write, () => context.push('$base/posts/new?type=${type.name}'))])
        else
          const ClubNote('모집 글은 회장과 부회장이 쓰고 지울 수 있어요.'),
      ],
    );
  }
}
