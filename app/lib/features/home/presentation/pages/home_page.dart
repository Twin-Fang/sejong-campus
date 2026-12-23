import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../menu/presentation/widgets/shortcut_section.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import '../widgets/calendar_section.dart';
import '../widgets/fit_section.dart';
import '../widgets/hero_section.dart';
import '../widgets/home_section.dart';
import '../widgets/knowledge_section.dart';
import '../widgets/open_section.dart';
import '../widgets/outside_section.dart';
import '../widgets/today_section.dart';
import '../widgets/upcoming_section.dart';

/// 홈. 구역마다 따로 불러오고 따로 실패한다. 첫 구역은 앱에만 있고, 그 아래 순서는 웹(web/app/(app)/page.tsx)을 따른다.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _closing = GlobalKey();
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
              HeroSection(onClosing: () => _show(_closing), onOutside: () => _show(_outside)),
              const ShortcutSection(),
              ClosingSection(key: _closing),
              const EventsSection(),
              const CalendarSection(),
              const OpenSection(),
              const UpcomingSection(),
              if (loggedIn) ...[
                const FitSection(),
                Column(
                  key: _outside,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final kind in PickKind.values) OutsideSection(kind: kind)],
                ),
                const KnowledgeSection(),
              ],
              HomeSection(
                title: '더 궁금한 게 있나요?',
                linkLabel: '물어보기',
                onLink: () => context.push('/search'),
                child: const SectionNote('공지를 하나씩 찾아보지 않아도 돼요. 물어보면 근거가 된 공지와 함께 알려 드려요.'),
              ),
            ],
          ),
        ),
      ],
    );
    return RefetchOnReturn(path: '/', onReturn: _refetch, child: page);
  }
}
