import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_activity.dart';
import '../../domain/entities/club_office.dart';
import '../club_labels.dart';
import '../interview_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_logo.dart';
import '../widgets/club_parts.dart';

/// 내가 할 일, 내가 속한 동아리, 내 지원서, 저장한 동아리, 내가 운영하는 동아리, 넘겨받을 때 쓰는 내 코드.
class MyClubsPage extends ConsumerWidget {
  const MyClubsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myClubsProvider), clubs = ref.watch(clubListProvider), work = ref.watch(myClubWorkProvider);
    final error = mine.error ?? clubs.error ?? work.error;
    void reload() {
      ref.invalidate(clubListProvider);
      ref.invalidate(myClubWorkProvider);
      ref.invalidate(myClubsProvider);
    }

    return switch ((mine.value, clubs.value, work.value)) {
      (final mine?, final clubs?, final work?) => _content(
        context,
        mine,
        work,
        {for (final club in clubs) club.id: club},
        // 실패하면 보던 목록을 그대로 둔다
        onRefresh: () {
          reload();
          return ref.read(myClubsProvider.future).then((_) {}, onError: (_) {});
        },
      ),
      // 떠 있는 하단 메뉴가 버튼을 가리지 않게 비운다
      _ when error != null => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: MessageView.error(error, title: '내 동아리를 불러오지 못했어요', onRetry: reload),
      ),
      _ => const SkeletonSections(),
    };
  }

  Widget _content(
    BuildContext context,
    MyClubs mine,
    ({List<ClubHome> homes, List<MyRecruit> recruits}) work,
    Map<String, ClubSummary> clubs, {
    required Future<void> Function() onRefresh,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final saved = [for (final id in mine.saved) ?clubs[id]];
    final waiting = mine.applications.where((it) => it.status != ClubApplicationStatus.approved);
    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
      child: child,
    );
    Widget heading(String text) => padded(Semantics(header: true, child: Text(text, style: textTheme.titleLarge)));
    Widget note(String text) => padded(Text(keepWords(text), style: textTheme.bodyMedium));
    // 할 일마다 어느 동아리의 일인지 함께 적는다
    final tasks = [
      for (final home in work.homes) ...[
        for (final (:title, :about, :path) in home.tasks.map((it) => taskText(home.clubId, it)))
          ClubTapRow(title: title, about: home.name, state: about, isTodo: true, onTap: () => context.push(path)),
        if (home.unreadNotices > 0)
          ClubTapRow(
            title: '새 공지 ${home.unreadNotices}개',
            about: home.name,
            onTap: () => context.push('/clubs/${home.clubId}/notices'),
          ),
      ],
    ];
    return AppRefreshView.list(
      onRefresh: onRefresh,
      // 떠 있는 하단 메뉴에 가리지 않게 끝을 비운다
      padding: EdgeInsets.only(top: AppSpace.s12, bottom: AppSpace.s12 + MediaQuery.paddingOf(context).bottom),
      children: [
        if (mine.waiting.isNotEmpty) ...[
          heading('승인을 기다리는 동아리'),
          for (final club in mine.waiting)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: ClubTapRow(
                title: club.name,
                about: requestedText(club.requestedAt),
                state: '승인을 기다리고 있어요',
                lead: ClubLogo(name: club.name, logo: clubs[club.clubId]?.logo),
                onTap: () => context.push('/clubs/join?club=${club.clubId}'),
              ),
            ),
          const SizedBox(height: AppSpace.s28),
        ],
        if (tasks.isNotEmpty) ...[
          heading('내가 할 일 ${tasks.length}'),
          for (final task in tasks)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: task,
            ),
          const SizedBox(height: AppSpace.s28),
        ],
        if (mine.joined.isNotEmpty) ...[
          heading('내가 속한 동아리'),
          for (final club in mine.joined)
            AppRow(
              label: club.name,
              description: clubs[club.clubId]?.activity,
              onTap: () => context.push('/clubs/${club.clubId}'),
            ),
          const SizedBox(height: AppSpace.s28),
        ],
        if (work.recruits.isNotEmpty) ...[
          heading('내 지원서 ${work.recruits.length}'),
          for (final it in work.recruits)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: ClubTapRow(
                title: it.clubName,
                about: [
                  it.title,
                  didAgo(it.submittedAt, '지원했어요'),
                  if (!it.isClosed && it.endsOn != null) '${recruitEnd(it.endsOn!, it.endsTime)}에 마감해요',
                ].join(' · '),
                state: myRecruitState(it).label,
                isTodo: myRecruitState(it).isTodo,
                onTap: () => context.push('/clubs/${it.clubId}/recruits/${it.postId}'),
              ),
            ),
          const SizedBox(height: AppSpace.s28),
        ],
        heading('저장한 동아리'),
        if (saved.isEmpty) note('마음에 드는 동아리를 저장해 보세요. 모집 시작과 마감을 알려 드려요.'),
        for (final club in saved)
          AppRow(
            label: club.name,
            value: club.recruit == null ? null : recruitLabel(club.recruit!),
            onTap: () => context.push('/clubs/${club.id}'),
          ),
        const SizedBox(height: AppSpace.s28),
        heading('내가 운영하는 동아리'),
        if (mine.managed.isEmpty) note('운영진으로 신청하면 소개를 고치고 모집 글을 올릴 수 있어요.'),
        for (final club in mine.managed)
          AppRow(label: club.name, value: club.grade.label, onTap: () => context.push('/clubs/${club.clubId}/manage')),
        for (final application in waiting) ...[
          AppRow(
            label: clubs[application.clubId]?.name ?? '',
            value: '${application.role} 신청 · ${application.status.label}',
          ),
          if (application.rejectReason case final reason?) note('이유: $reason'),
        ],
        padded(AppButton(label: '운영진으로 신청하기', neutral: true, onPressed: () => context.push('/clubs/apply'))),
        const SizedBox(height: AppSpace.s28),
        heading('내 코드'),
        note('지금 운영진에게 알려 주면 동아리를 넘겨받을 수 있어요.'),
        padded(Text(mine.transferCode, style: textTheme.headlineMedium)),
        padded(
          AppButton(
            label: '코드 복사하기',
            neutral: true,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: mine.transferCode));
              if (context.mounted) showNotice(context, '코드를 복사했어요');
            },
          ),
        ),
      ],
    );
  }
}
