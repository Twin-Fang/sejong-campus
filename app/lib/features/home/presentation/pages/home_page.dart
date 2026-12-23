import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../menu/presentation/widgets/shortcut_section.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import '../widgets/calendar_section.dart';
import '../widgets/fit_section.dart';
import '../widgets/home_section.dart';
import '../widgets/knowledge_section.dart';
import '../widgets/open_section.dart';
import '../widgets/outside_section.dart';
import '../widgets/today_section.dart';
import '../widgets/upcoming_section.dart';

/// 홈. 구역마다 따로 불러오고 따로 실패한다. 순서는 웹(web/app/(app)/page.tsx)과 같다.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _outside = GlobalKey();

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
    final page = RefreshIndicator(
      onRefresh: _pull,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        // 구역이 화면에서 벗어나도 고른 달과 분야가 남게 한 번에 그린다
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Hero(loggedIn: loggedIn, outside: _outside),
            const ShortcutSection(),
            const TodaySection(),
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
    );
    return RefetchOnReturn(path: '/', onReturn: _refetch, child: page);
  }
}

class _Hero extends ConsumerWidget {
  const _Hero({required this.loggedIn, required this.outside});

  final bool loggedIn;
  final GlobalKey outside;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final student = loggedIn ? ref.watch(meProvider) : null;
    final me = student == null || student.isReloading ? null : student.value;
    final closing = me == null ? null : ref.watch(closingTodayProvider).value;
    final eligible = me == null ? 0 : (ref.watch(activityProvider).value?.eligibleNow ?? 0);
    final found = me == null
        ? 0
        : PickKind.values.fold(0, (n, kind) => n + (ref.watch(picksProvider(kind)).value?.length ?? 0));
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, AppSpace.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s12,
        children: [
          Text('지금 캠퍼스에서\n무슨 일이 있나요?', style: textTheme.headlineMedium),
          if (me != null && closing != null)
            Text(
              '${me.name} 님, 오늘 마감이 ${closing.length}건'
              '${eligible > 0 ? ', 지원할 수 있는 공지가 $eligible건' : ''} 있어요.',
              style: textTheme.bodyLarge,
            ),
          // 학교 밖 구역은 한참 아래라 첫 화면에서 바로 가게 한다
          if (found > 0)
            AppLinkButton(
              label: '학교 밖 공모전·대외활동 $found건 보기',
              onPressed: () => Scrollable.ensureVisible(outside.currentContext!),
            ),
        ],
      ),
    );
  }
}
