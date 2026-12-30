import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../chat/presentation/chat_labels.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/study_timer.dart';
import '../../study_timer_providers.dart';
import '../providers/study_timer_provider.dart';
import '../study_timer_labels.dart';
import '../widgets/study_rank_parts.dart';
import '../widgets/study_ring.dart';

const _shownRanks = 4;

/// 공부 타이머: 고리와 시작, 끝내기, 오늘 친구 순위.
class StudyTimerPage extends ConsumerWidget {
  const StudyTimerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:isLoaded, :failure) = ref.watch(
      studyTimerProvider.select((view) => (isLoaded: view.status != null, failure: view.failure)),
    );
    final timer = ref.read(studyTimerProvider.notifier);
    void refresh() {
      timer.refresh();
      ref.invalidate(studyRankingProvider);
    }

    return RefetchOnReturn(
      path: studyTimerPath,
      onReturn: refresh,
      child: BackScaffold(
        title: '공부 타이머',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.s16),
            // 머리줄의 높이가 정해져 있어 글자를 더 키우지 않는다
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: AppLinkButton(label: '내 기록', arrow: true, onPressed: () => context.push(studyRecordsPath)),
            ),
          ),
        ],
        body: isLoaded
            ? AppRefreshView.list(
                onRefresh: () async {
                  ref.invalidate(studyRankingProvider);
                  await timer.refresh();
                },
                padding: const EdgeInsets.only(bottom: AppSpace.s24),
                children: const [_Stage(), SectionGap(), _TodayRanking()],
              )
            : failure != null
            ? MessageView.error(failure, title: '타이머를 불러오지 못했어요', onRetry: timer.retry)
            : const SkeletonPage(
                children: [
                  Center(child: Skeleton(width: 232, height: 232, radius: 116)),
                  SizedBox(height: AppSpace.s20),
                  Skeleton(height: 56),
                  SizedBox(height: AppSpace.s28),
                  SkeletonRow(leading: 36),
                  SkeletonRow(leading: 36),
                ],
              ),
      ),
    );
  }
}

/// 고리와 버튼. 상태가 바뀔 때만 다시 그리고, 흐르는 시간은 [StudyRing]이 그린다.
class _Stage extends ConsumerWidget {
  const _Stage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:isRunning, :limitAt, :ended) = ref.watch(
      studyTimerProvider.select(
        (view) =>
            (isRunning: view.running != null, limitAt: view.isAsking ? view.running!.limitAt : null, ended: view.ended),
      ),
    );
    final timer = ref.read(studyTimerProvider.notifier), textTheme = Theme.of(context).textTheme;
    Future<void> press(Future<void> Function() action) async {
      AppHaptics.light();
      await attempt(context, action);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: StudyRing()),
          if (limitAt == null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: Text(
                keepWords(switch (ended?.reason) {
                  StudyEndReason.left => '다른 앱을 써서 ${chatClockText(ended!.endedAt)}에 멈췄어요',
                  StudyEndReason.timedOut => '답이 없어 ${chatClockText(ended!.endedAt)}에 끝났어요',
                  _ => '다른 앱을 쓰면 멈춰요. 화면은 꺼도 돼요.',
                }),
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            ),
          if (limitAt != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s16),
              child: Wrap(
                spacing: AppSpace.s12,
                runSpacing: AppSpace.s8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(keepWords('아직 공부 중이에요?'), style: textTheme.bodyLarge),
                        Text(keepWords('${chatClockText(limitAt)}에 끝나요'), style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  AppButton(label: '계속하기', compact: true, onPressed: () => press(timer.keepGoing)),
                ],
              ),
            ),
          SizedBox(height: limitAt == null ? AppSpace.s20 : AppSpace.s12),
          AppButton(
            label: isRunning ? '공부 끝내기' : '공부 시작하기',
            neutral: limitAt != null,
            onPressed: () => press(isRunning ? timer.stop : timer.start),
          ),
        ],
      ),
    );
  }
}

/// 오늘 친구 순위 네 줄. 도는 동안 내 줄은 지금까지의 시간이다.
class _TodayRanking extends ConsumerWidget {
  const _TodayRanking();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(studyRankingProvider(todayFriends)), ranking = currentOf(async);
    final me = currentOf(ref.watch(meProvider));
    final textTheme = Theme.of(context).textTheme;
    void open() {
      ref.invalidate(studyRankingProvider);
      context.push(studyRankingPath);
    }

    if (ranking == null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpace.s20),
        child: async.hasError && !async.isLoading
            ? SectionFailed(
                '순위를 불러오지 못했어요. ${errorMessageOf(async.error!)}',
                onRetry: () => ref.invalidate(studyRankingProvider),
              )
            : const Column(children: [SkeletonRow(leading: 36), SkeletonRow(leading: 36)]),
      );
    }
    if (!ranking.isJoined) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s32, AppSpace.s28, AppSpace.s32, 0),
        child: Column(
          children: [
            StudyTrio(mine: me?.avatar ?? gateFace, size: 52, mySize: 76),
            const SizedBox(height: AppSpace.s16),
            Text(keepWords('친구와 함께 견줘 보세요'), textAlign: TextAlign.center, style: textTheme.bodyLarge),
            AppLinkButton(label: '순위에 참여하기', arrow: true, onPressed: open),
          ],
        ),
      );
    }
    final entries = me == null || ranking.isExcluded
        ? ranking.entries
        : _withMe(ref, ranking.entries, me.name, me.avatar);
    final mine = entries.indexWhere((it) => it.isMine);
    final shown = mine >= _shownRanks
        ? [...entries.take(_shownRanks - 1), entries[mine]]
        : entries.take(_shownRanks).toList();
    final hasFriend = entries.any((it) => !it.isMine);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(container: true, header: true, child: Text('오늘 친구 순위', style: textTheme.titleLarge)),
              AppLinkButton(label: '모두 보기', arrow: true, onPressed: open),
            ],
          ),
        ),
        StudyRankRows([for (final entry in shown) StudyRankRow.student(entry)]),
        if (!hasFriend) const StudyFindFriends(),
      ],
    );
  }

  /// 보이는 시간이 바뀌는 1분마다 다시 세운다.
  List<StudyRankEntry> _withMe(WidgetRef ref, List<StudyRankEntry> entries, String name, ProfileFace face) {
    ref.watch(studyTimerProvider.select((view) => view.todaySeconds ~/ 60));
    return rankWithMine(entries, (
      rank: 0,
      name: name,
      admissionYear: '',
      major: null,
      face: face,
      isMine: true,
      seconds: ref.read(studyTimerProvider).todaySeconds,
    ));
  }
}
