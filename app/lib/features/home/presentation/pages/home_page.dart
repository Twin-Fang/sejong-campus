import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../community/presentation/providers/community_data_providers.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../menu/presentation/widgets/shortcut_section.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import '../widgets/calendar_section.dart';
import '../widgets/community_section.dart';
import '../widgets/events_section.dart';
import '../widgets/fit_section.dart';
import '../widgets/hero_section.dart';
import '../widgets/knowledge_section.dart';
import '../widgets/open_section.dart';
import '../widgets/outside_section.dart';
import '../widgets/upcoming_section.dart';

/// 홈. 구역마다 따로 불러오고 따로 실패한다. 순서는 웹과 다르다: 나와 상관있는 것부터 보이고, 긴 목록은 3건만 먼저 보인다.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _open = GlobalKey();
  final _outside = GlobalKey();

  void _show(GlobalKey section) => Scrollable.ensureVisible(section.currentContext!);

  /// 보던 값은 둔 채 다시 받는다.
  void _refetch() {
    // 내 정보를 다시 받으면 학생 구역이 비었다가 차서, 못 받았을 때만 다시 받는다
    if (ref.read(meProvider).hasError) ref.invalidate(meProvider);
    for (final provider in <ProviderOrFamily>[
      savesProvider,
      eventsNowProvider,
      closingTodayProvider,
      openListProvider,
      upcomingProvider,
      recommendationsProvider,
      activityProvider,
      homePostsProvider,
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
    await ref.read(closingTodayProvider.future).then<void>((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    final page = AppRefreshView(
      onRefresh: _pull,
      slivers: [
        // 구역이 화면에서 벗어나도 고른 달과 분야가 남게 한 번에 그린다
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HeroSection(onClosing: () => _show(_open), onOutside: () => _show(_outside)),
              const ShortcutSection(),
              const EventsSection(),
              if (loggedIn) const FitSection(),
              OpenSection(key: _open),
              const CalendarSection(),
              if (loggedIn)
                Column(
                  key: _outside,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final kind in PickKind.values) OutsideSection(kind: kind)],
                ),
              const UpcomingSection(),
              if (loggedIn) const KnowledgeSection(),
              const CommunitySection(),
              // 떠 있는 하단 메뉴가 마지막 줄을 가리지 않게 비운다
              SizedBox(height: MediaQuery.paddingOf(context).bottom),
            ],
          ),
        ),
      ],
    );
    return RefetchOnReturn(path: '/', onReturn: _refetch, child: page);
  }
}
