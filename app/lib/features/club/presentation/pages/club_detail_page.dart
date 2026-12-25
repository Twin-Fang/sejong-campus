import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/club.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_logo.dart';
import '../widgets/club_member_links.dart';
import '../widgets/club_save_button.dart';
import '../widgets/next_clubs.dart';

const _hall = '학생회관';

class ClubDetailPage extends ConsumerWidget {
  const ClubDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myClubsProvider).value;
    return BackScaffold(
      body: switch (ref.watch(clubDetailProvider(id))) {
        AsyncValue(value: final club?) => _Detail(
          club: club,
          managed: mine?.managed.any((it) => it.clubId == id) ?? false,
          joined: mine?.joined.any((it) => it.clubId == id) ?? false,
        ),
        AsyncValue(isLoading: true) => const SkeletonPage(
          children: [
            SkeletonRow(leading: 64, isRound: true, lines: [.5, .35]),
            SkeletonLine(1),
            SizedBox(height: AppSpace.s10),
            SkeletonLine(.6),
            SizedBox(height: AppSpace.s32),
            SkeletonLine(.35, height: 22),
            SizedBox(height: AppSpace.s20),
            SkeletonFacts(),
          ],
        ),
        AsyncValue(:final error?) => MessageView.error(error, onRetry: () => ref.invalidate(clubDetailProvider(id))),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.club, required this.managed, required this.joined});

  final Club club;
  final bool managed;
  final bool joined;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final basics = club.basics, room = basics.room, channelUrl = club.channelUrl, sourceUrl = club.sourceUrl;
    final recruits = club.posts.where((post) => post.recruit != null);
    final live = recruits.where((post) => post.recruit!.status != RecruitStatus.closed).toList();
    final past = recruits.where((post) => post.recruit!.status == RecruitStatus.closed).toList();
    final news = club.posts.where((post) => post.type == ClubPostType.news).toList();
    final applyUrl = live
        .where((post) => post.recruit!.status == RecruitStatus.open && post.linkUrl != null)
        .firstOrNull
        ?.linkUrl;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.s20),
            children: [
              Row(
                spacing: AppSpace.s14,
                children: [
                  ClubLogo(name: basics.name, logo: basics.logo, size: 64),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(header: true, child: Text(basics.name, style: textTheme.headlineMedium)),
                        Text('${basics.division.label}분과 · ${basics.kind.label}', style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  ClubSaveButton(clubId: basics.id),
                ],
              ),
              if (basics.summary case final summary?) ...[
                const SizedBox(height: AppSpace.s14),
                Text(keepWords(summary), style: textTheme.bodyLarge),
              ],
              if (managed || joined) ...[const SizedBox(height: AppSpace.s14), ClubMemberLinks(clubId: basics.id)],
              if (managed) ...[
                const SizedBox(height: AppSpace.s8),
                AppButton(
                  label: '동아리 관리하기',
                  neutral: true,
                  onPressed: () => context.push('/clubs/${basics.id}/manage'),
                ),
              ],
              for (final post in live) ...[
                _Heading(post.title),
                Text(
                  [
                    recruitLabel(post.recruit!),
                    if (post.endsOn != null) periodLabel(post.startsOn, post.endsOn),
                  ].join(' · '),
                  style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold, color: context.colors.fgBrand),
                ),
                _PostBody(post),
              ],
              const _Heading('동아리 소개'),
              if (club.description case final description?)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s8),
                  child: Text(keepWords(description), style: textTheme.bodyLarge),
                ),
              _Fact('하는 일', basics.activity),
              _Fact('모임', club.meeting),
              _Fact('회비', club.fee),
              _Fact('방', room),
              if (room != null && room.startsWith(_hall))
                _Link('지도에서 보기', () => context.go(Uri(path: '/map', queryParameters: {'building': _hall}).toString())),
              if (channelUrl != null) _Link('공식 채널 보기', () => openLink(context, channelUrl)),
              if (basics.summary == null && !managed) ...[
                const SizedBox(height: AppSpace.s12),
                Text(keepWords('동아리가 직접 쓴 소개를 기다리고 있어요.'), style: textTheme.bodyMedium),
                _Link('운영진으로 신청하기', () => context.push('/clubs/apply?club=${basics.id}')),
              ],
              if (news.isNotEmpty) const _Heading('소식'),
              for (final post in news)
                _FoldedPost(
                  post,
                  when: post.startsOn == null
                      ? '${monthDay(post.createdAt)}에 올렸어요'
                      : post.endsOn == null || post.endsOn == post.startsOn
                      ? monthDay(post.startsOn!)
                      : periodLabel(post.startsOn, post.endsOn),
                ),
              if (past.isNotEmpty) const _Heading('지난 모집'),
              for (final post in past)
                _FoldedPost(post, when: '${post.startsOn!.year}년 ${periodLabel(post.startsOn, post.endsOn)}'),
              if (sourceUrl != null && club.checkedOn != null) ...[
                const SizedBox(height: AppSpace.s28),
                Text(
                  keepWords('이름, 분과, 하는 일, 방은 학교 페이지에서 ${pastDateLabel(club.checkedOn!)}에 확인했어요.'),
                  style: textTheme.bodyMedium,
                ),
                _Link('학교 페이지 보기', () => openLink(context, sourceUrl)),
              ],
              NextClubs(club: basics, clubs: ref.watch(clubListProvider).value ?? const []),
            ],
          ),
        ),
        if (applyUrl != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: AppButton(label: '지원하러 가기', onPressed: () => openLink(context, applyUrl)),
          ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s28, bottom: AppSpace.s4),
    child: Semantics(header: true, child: Text(keepWords(text), style: Theme.of(context).textTheme.titleLarge)),
  );
}

class _Link extends StatelessWidget {
  const _Link(this.label, this.onPressed);

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: AppLinkButton(label: label, arrow: true, onPressed: onPressed),
  );
}

/// 이름과 값 한 줄. 값이 없으면 그리지 않는다.
class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    if (value == null) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s12,
          children: [
            Expanded(flex: 2, child: Text(label, style: textTheme.bodyMedium)),
            Expanded(flex: 5, child: Text(keepWords(value), style: textTheme.bodyLarge)),
          ],
        ),
      ),
    );
  }
}

class _PostBody extends StatelessWidget {
  const _PostBody(this.post);

  final ClubPost post;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (post.image case final image?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.r3),
              child: Image.network(
                image.url,
                semanticLabel: '${post.title} 포스터',
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        if (post.content.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Text(keepWords(post.content), style: Theme.of(context).textTheme.bodyLarge),
          ),
        _Fact('대상', post.target),
        _Fact('지원 방법', post.applyMethod),
      ],
    );
  }
}

/// 누르면 펼쳐지는 소식이나 지난 모집.
class _FoldedPost extends StatelessWidget {
  const _FoldedPost(this.post, {required this.when});

  final ClubPost post;
  final String when;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final linkUrl = post.linkUrl;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      title: Text(keepWords(post.title), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
      subtitle: Text(when, style: textTheme.bodyMedium),
      children: [
        _PostBody(post),
        if (post.type == ClubPostType.news && linkUrl != null) _Link('자세히 보기', () => openLink(context, linkUrl)),
      ],
    );
  }
}
