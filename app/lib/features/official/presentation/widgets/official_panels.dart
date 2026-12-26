import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../club/domain/entities/club.dart';
import '../../../club/presentation/club_labels.dart';
import '../../../club/presentation/providers/club_data_providers.dart';
import '../../../club/presentation/widgets/club_parts.dart';
import '../../../event/presentation/widgets/event_rows.dart';
import '../../../feed/presentation/feed_labels.dart' show newsPath;
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../../student_news/presentation/providers/student_news_data_providers.dart';
import '../../../student_news/presentation/student_news_labels.dart';
import '../../../student_news/presentation/widgets/news_cell.dart';
import '../../domain/entities/official.dart';
import '../providers/official_data_providers.dart';

const _flagPath = 'M6 20V4.5M6 5h11l-2.5 4L17 13H6';
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

Widget _pending(AsyncValue<Object?> async, String failed, VoidCallback onRetry) => Padding(
  padding: _side.add(const EdgeInsets.symmetric(vertical: AppSpace.s16)),
  child: async.hasError && !async.isLoading
      ? SectionFailed('$failed ${errorMessageOf(async.error!)}', onRetry: onRetry)
      : const SkeletonRow(lines: [.4, .6, .5]),
);

/// 끌어서 다시 받을 때 행사 탭의 두 가지를 함께 받는다.
Future<void> refreshOfficialEvents(WidgetRef ref, String id) {
  ref
    ..invalidate(officialEventsProvider(id))
    ..invalidate(studentNewsListProvider);
  return Future.wait([ref.read(officialEventsProvider(id).future), ref.read(studentNewsListProvider.future)]);
}

/// 신청받는 행사와 그 단체의 이름으로 올린 학생 소식. 따로 받고 따로 실패한다.
class OfficialEvents extends ConsumerWidget {
  const OfficialEvents(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(officialEventsProvider(id)), newsAsync = ref.watch(studentNewsListProvider);
    final events = currentOf(eventsAsync);
    final news = newsAsync.value?.where((it) => hostAccountId(it.host) == id).toList();
    if (events != null && news != null && events.isEmpty && news.isEmpty) {
      return const EmptyView(icon: newsPath, title: '행사를 기다리고 있어요', message: '행사를 열면 여기에서 신청할 수 있어요.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (events == null)
          _pending(eventsAsync, '행사를 불러오지 못했어요.', () => ref.invalidate(officialEventsProvider(id)))
        else if (events.isNotEmpty) ...[
          const EventHeading('신청받는 행사예요'),
          EventRows(events, now: DateTime.now()),
        ],
        if (news == null)
          _pending(newsAsync, '학생 소식을 불러오지 못했어요.', () => ref.invalidate(studentNewsListProvider))
        else if (news.isNotEmpty) ...[
          const EventHeading('학생 소식에 올렸어요'),
          const SizedBox(height: AppSpace.s8),
          Padding(padding: _side, child: NewsGrid(news)),
        ],
      ],
    );
  }
}

/// 동아리가 지금 모집하거나 곧 모집하는 글.
class OfficialRecruits extends ConsumerWidget {
  const OfficialRecruits(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(clubDetailProvider(id)), club = async.value;
    if (club == null) return _pending(async, '모집 글을 불러오지 못했어요.', () => ref.invalidate(clubDetailProvider(id)));
    final live = [
      for (final post in club.posts)
        if (post.recruit case final recruit? when recruit.status != RecruitStatus.closed)
          (post: post, recruit: recruit),
    ];
    if (live.isEmpty) {
      return const EmptyView(icon: _flagPath, title: '새 모집을 기다리고 있어요', message: '새 부원을 모집하면 여기에 보여요.');
    }
    return Padding(
      padding: _side.add(const EdgeInsets.only(top: AppSpace.s8)),
      child: Column(
        children: [
          for (final (:post, :recruit) in live)
            ClubTapRow(
              title: post.title,
              about: [recruitLabel(recruit), if (recruit.endsOn != null) recruitPeriod(recruit)].join(' · '),
              lead: const LineIcon(_flagPath),
              onTap: () => context.push('/clubs/$id'),
            ),
        ],
      ),
    );
  }
}

class OfficialAbout extends StatelessWidget {
  const OfficialAbout(this.account, {super.key});

  final OfficialProfile account;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _side.add(const EdgeInsets.only(top: AppSpace.s8)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClubFact('종류', account.kind),
        const Divider(),
        const ClubFact('공식 계정', '세종캠퍼스가 확인한 단체예요'),
        if (account.isClub) ...[
          const Divider(),
          AppLinkButton(label: '동아리 화면으로 가기', arrow: true, onPressed: () => context.push('/clubs/${account.id}')),
        ],
      ],
    ),
  );
}
