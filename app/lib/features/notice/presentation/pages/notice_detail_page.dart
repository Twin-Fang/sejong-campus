import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../gather/presentation/gather_labels.dart' show contestGatherPath;
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../router/locations.dart';
import '../../../saves/presentation/widgets/save_button.dart';
import '../../domain/entities/notice.dart';
import '../../domain/entities/notice_category.dart';
import '../../domain/entities/notice_detail.dart';
import '../notice_labels.dart';
import '../providers/notice_detail_provider.dart';
import '../verdict_line.dart';
import '../widgets/category_icon.dart';
import '../widgets/condition_row.dart';
import '../widgets/next_notices.dart';

const _note = '이 화면은 원문에서 뽑은 내용이에요. 지원하기 전에 원문을 꼭 확인해 주세요.';

/// 공지 상세. 로그인 없이 열리고, 판정만 로그인해야 나온다.
class NoticeDetailPage extends ConsumerWidget {
  const NoticeDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(noticeDetailProvider(id));
    return BackScaffold(
      title: '공지',
      body: detail.when(
        loading: () => const SkeletonDetail(facts: 3),
        error: (error, _) {
          // 400은 주소의 공지 번호 모양이 틀린 것이라 없는 공지와 같다
          final gone = error is AppException && (error.statusCode == 404 || error.statusCode == 400);
          return gone
              ? MessageView(
                  scene: SolidScene.gone,
                  title: '공지를 찾지 못했어요',
                  message: '주소가 바뀌었을 수 있어요. 홈에서 궁금한 것을 물어보세요.',
                  actionLabel: '홈으로 가기',
                  onAction: () => context.go('/'),
                )
              : MessageView.error(
                  error,
                  title: '공지를 불러오지 못했어요',
                  onRetry: () => ref.invalidate(noticeDetailProvider(id)),
                );
        },
        data: (detail) => _Body(detail: detail, loggedIn: ref.watch(sessionTokenProvider) != null),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.detail, required this.loggedIn});

  final NoticeDetail detail;
  final bool loggedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final notice = detail.notice;
    final gone = notice.status == NoticeStatus.gone;
    final hasConditions = detail.eligibility.any((g) => g.conditions.isNotEmpty);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s32),
            children: [
              Row(
                spacing: AppSpace.s10,
                children: [
                  LineIcon(notice.category.iconPath, size: 28),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(notice.category.label, style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold)),
                        Text('${notice.organization} · ${monthDay(notice.postedAt)} 게시', style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(keepWords(notice.title), style: textTheme.titleLarge)),
                  SaveButton(notice: notice),
                ],
              ),
              const SizedBox(height: AppSpace.s24),
              _Verdict(line: verdictLine(detail, loggedIn: loggedIn)),
              const SizedBox(height: AppSpace.s24),
              if (notice.applyStart != null || notice.applyEnd != null)
                _Fact(
                  label: '신청',
                  children: [
                    Text(
                      periodLabel(notice.applyStart, notice.applyEnd, notice.applyEndTime),
                      style: textTheme.bodyLarge,
                    ),
                    if (detail.applyState == ApplyState.open && notice.applyEnd != null)
                      Text(
                        leftLabel(notice.applyEnd),
                        style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand),
                      ),
                  ],
                ),
              if (detail.event case final event?)
                _Fact(
                  label: '행사',
                  children: [
                    Text(eventLabel(event), style: textTheme.bodyLarge),
                    if (!event.timeKnown) Text('시간 미정', style: textTheme.bodyMedium),
                  ],
                ),
              if (detail.place case final place?)
                _Fact(
                  label: '장소',
                  children: [
                    Text(place.text, style: textTheme.bodyLarge),
                    for (final building in place.buildings)
                      AppLinkButton(
                        label: '$building 지도에서 보기',
                        onPressed: () =>
                            context.push(Uri(path: '/map', queryParameters: {'building': building}).toString()),
                      ),
                  ],
                ),
              if (hasConditions) ...[
                const Divider(height: 40),
                Text('지원 조건', style: textTheme.titleLarge),
                for (final group in detail.eligibility) ...[
                  if (group.program case final program?)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s16),
                      child: Text(
                        group.verdict == null ? program : '$program · ${group.verdict!.label}',
                        style: textTheme.bodyLarge,
                      ),
                    ),
                  for (final condition in group.conditions) ConditionRow(condition: condition),
                ],
              ],
              if (detail.submissions.isNotEmpty) ...[
                const Divider(height: 40),
                Text('제출 서류', style: textTheme.titleLarge),
                const SizedBox(height: AppSpace.s8),
                Text(detail.submissions.join(', '), style: textTheme.bodyMedium),
              ],
              if (detail.pastPosts.isNotEmpty) ...[
                const Divider(height: 40),
                Text('지난번에는 이때 올라왔어요', style: textTheme.titleLarge),
                const SizedBox(height: 8),
                for (final post in detail.pastPosts)
                  InkWell(
                    onTap: () => context.push('/notices/${post.id}'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 2,
                        children: [
                          Text(pastDateLabel(post.postedAt), style: textTheme.bodyLarge),
                          Text(post.title, style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ),
              ],
              if (!gone) ...[
                const Divider(height: 40),
                Text(_note, textAlign: TextAlign.center, style: textTheme.bodyMedium),
              ],
              NextNotices(notice: notice, similar: ref.watch(similarNoticesProvider(notice.id)).value ?? const []),
            ],
          ),
        ),
        if (!gone)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s12),
            child: Column(
              spacing: AppSpace.s8,
              children: [
                AppButton(label: '원문 보기', onPressed: () => openLink(context, detail.notice.url)),
                if (notice.category == NoticeCategory.contest && detail.applyState != ApplyState.closed)
                  AppButton(
                    label: '같이 나갈 사람 찾기',
                    neutral: true,
                    onPressed: () => context.push(contestGatherPath(notice.title, notice.applyEnd)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.line});

  final VerdictLine line;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = line.off ? context.colors.fgSubtle : context.colors.fgNeutral;
    return InkWell(
      // 로그인 전의 줄은 누르면 로그인한다
      onTap: line.needsLogin ? () => context.push(loginLocation()) : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s12,
        children: [
          LineIcon(line.iconPath, size: 28, color: color),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.title,
                  style: textTheme.titleLarge?.copyWith(color: color, fontWeight: AppFont.extraBold),
                ),
                if (line.note.isNotEmpty) Text(line.note, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(14) * 4,
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ],
      ),
    );
  }
}
