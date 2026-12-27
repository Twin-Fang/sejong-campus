import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../community/presentation/providers/community_data_providers.dart';
import '../../../chat/presentation/providers/chat_rooms_provider.dart';
import '../../../course/presentation/providers/course_data_providers.dart';
import '../../../course/presentation/widgets/course_sections.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../banner/banner_providers.dart';
import '../../../banner/domain/entities/app_banner.dart';
import '../../../banner/presentation/widgets/banner_slot.dart';
import '../../../me/presentation/providers/current_classes_provider.dart';
import '../../../me/presentation/providers/me_data_providers.dart';
import '../../../menu/presentation/widgets/shortcut_section.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../../student_news/presentation/providers/student_news_data_providers.dart';
import '../../../student_news/presentation/widgets/student_news_section.dart';
import '../../../todo/presentation/providers/todo_data_providers.dart';
import '../../../todo/presentation/widgets/today_todos_section.dart';
import '../../domain/entities/home_data.dart';
import '../../domain/entities/home_layout.dart';
import '../providers/home_data_providers.dart';
import '../widgets/calendar_section.dart';
import '../widgets/community_section.dart';
import '../widgets/events_section.dart';
import '../widgets/home_guide.dart';
import '../widgets/home_section.dart';
import '../widgets/news_section.dart';
import '../widgets/open_section.dart';
import '../widgets/week_section.dart';

const _bannerSlot = BannerSlot(BannerPlace.home, padding: EdgeInsets.all(AppSpace.s20), divided: true);

/// 홈. 구역마다 따로 불러오고 따로 실패한다. 오늘 내 하루가 먼저 나오고, 긴 목록은 3건만 먼저 보인다.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  /// 보던 값은 둔 채 다시 받는다.
  void _refetch() {
    // 내 정보를 다시 받으면 학생 구역이 비었다가 차서, 못 받았을 때만 다시 받는다
    if (ref.read(meProvider).hasError) ref.invalidate(meProvider);
    for (final provider in <ProviderOrFamily>[
      savesProvider,
      eventsNowProvider,
      academicProvider,
      mainClassesProvider,
      scheduleProvider,
      openListProvider,
      recommendationsProvider,
      topicNoticesProvider,
      labRecruitsProvider,
      homePostsProvider,
      studentNewsListProvider,
      unreadCountProvider,
      hasUnreadChatProvider,
      courseConnectionProvider,
      courseDeadlinesProvider,
      todoDayProvider,
      missionsProvider,
      bannersProvider(BannerPlace.home),
    ]) {
      ref.invalidate(provider);
    }
    // 학교 밖 추천은 오래 걸려, 받는 중이면 처음부터 다시 시키지 않는다
    if (ref.read(sessionTokenProvider) == null) return;
    for (final kind in PickKind.values) {
      if (!ref.read(picksProvider(kind)).isLoading) ref.invalidate(picksProvider(kind));
    }
  }

  Future<void> _pull() async {
    ref.invalidate(meProvider);
    _refetch();
    // 실패는 구역마다 알린다
    await ref.read(scheduleProvider.future).then<void>((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    final settings = ref.watch(appSettingsProvider);
    final page = AppRefreshView(
      onRefresh: _pull,
      slivers: [
        // 구역이 화면에서 벗어나도 고른 달과 분야가 남게 한 번에 그린다
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 새 기능 말풍선이 떠 있는 동안 꾸미기 버튼을 가리지 않게 그만큼 내린다
              if (loggedIn)
                ListenableBuilder(
                  listenable: settings,
                  builder: (context, _) => SizedBox(
                    height: settings.menuTip ? MediaQuery.textScalerOf(context).scale(AppSpace.s40 + AppSpace.s8) : 0,
                  ),
                ),
              WeekSection(onRetry: _refetch),
              if (loggedIn)
                ..._mySections()
              else ...const [
                ShortcutSection(),
                _bannerSlot,
                EventsSection(),
                CommunitySection(),
                OpenSection(),
                CalendarSection(),
              ],
              // 떠 있는 하단 메뉴가 마지막 줄을 가리지 않게 비운다
              SizedBox(height: MediaQuery.paddingOf(context).bottom),
            ],
          ),
        ),
      ],
    );
    return RefetchOnReturn(path: '/', onReturn: _refetch, child: page);
  }

  /// 학생이 정한 순서의 구역. 구성을 받기 전에는 자리만 잡아 구역이 나중에 뒤바뀌지 않게 한다.
  List<Widget> _mySections() {
    final layout = ref.watch(homeLayoutProvider);
    if (layout == null) {
      return const [HomeSection(title: '내 소식', child: Skeleton(height: 160))];
    }
    return [
      const HomeGuide(),
      for (final area in layout.areas) ...[
        // 학생 소식을 숨긴 학생에게도 그 자리에 보인다
        if (area == HomeArea.studentNews) _bannerSlot,
        if (!layout.hidden.contains(area))
          KeyedSubtree(
            key: ValueKey(area),
            child: switch (area) {
              HomeArea.todos => const TodayTodosSection(),
              HomeArea.courses => const CourseDueSection(),
              HomeArea.news => NewsSection(topics: layout.topics),
              HomeArea.studentNews => const StudentNewsSection(),
              HomeArea.shortcuts => ShortcutSection(features: layout.shortcuts),
              HomeArea.community => const CommunitySection(),
              HomeArea.events => const EventsSection(),
              HomeArea.calendar => const CalendarSection(),
            },
          ),
      ],
    ];
  }
}
