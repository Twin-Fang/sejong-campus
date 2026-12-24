import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../intro/presentation/widgets/guest_view.dart';
import '../../../menu/presentation/widgets/menu_button.dart';
import '../community_tab.dart';
import '../providers/community_data_providers.dart';
import '../widgets/community_feed.dart';
import '../widgets/community_gate.dart';
import 'community_home_page.dart';
import 'notifications_page.dart';

const _searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM15.5 15.5 20 20';
const _closePath = 'M7 7l10 10M17 7L7 17';

/// 본체의 갈래인 커뮤니티. 하단 메뉴가 고른 [tab]의 화면을 보인다. 메뉴는 본체의 틀이 그린다.
class CommunityHubPage extends ConsumerStatefulWidget {
  const CommunityHubPage({super.key, required this.tab});

  final CommunityTab tab;

  @override
  ConsumerState<CommunityHubPage> createState() => _CommunityHubPageState();
}

class _CommunityHubPageState extends ConsumerState<CommunityHubPage> {
  bool _searching = false;

  /// 한 번이라도 연 탭. 처음 열 때 받고, 그 뒤로는 보던 자리를 남긴다.
  late final _opened = {widget.tab};

  // 탭마다 따로 두어야 상태 막대를 눌렀을 때 보고 있는 탭만 맨 위로 간다
  final _scrolls = [for (final _ in CommunityTab.values) ScrollController()];

  @override
  void didUpdateWidget(CommunityHubPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab == widget.tab || _opened.add(widget.tab) || widget.tab != CommunityTab.activity) return;
    // 다시 연 내 활동에는 그사이 온 알림이 있어야 한다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refetch();
    });
  }

  @override
  void dispose() {
    for (final scroll in _scrolls) {
      scroll.dispose();
    }
    super.dispose();
  }

  void _refetch() {
    ref.invalidate(homePostsProvider);
    ref.invalidate(communityHeadProvider);
    ref.invalidate(notificationsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final tab = widget.tab;
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    return RefetchOnReturn(
      path: CommunityTab.home.path,
      onReturn: _refetch,
      child: PrimaryScrollController(
        controller: _scrolls[tab.index],
        child: Scaffold(
          appBar: AppBar(
            titleSpacing: AppSpace.s20,
            title: Semantics(header: true, child: Text(tab.label, style: Theme.of(context).textTheme.headlineSmall)),
            actions: [
              if (tab == CommunityTab.boards && ref.watch(consentedProvider))
                IconButton(
                  tooltip: _searching ? '검색 닫기' : '글 검색',
                  onPressed: () => setState(() => _searching = !_searching),
                  icon: LineIcon(_searching ? _closePath : _searchPath),
                ),
              const MenuButton(),
            ],
          ),
          body: IndexedStack(
            index: tab.index,
            children: [
              for (final tab in CommunityTab.values)
                PrimaryScrollController(
                  controller: _scrolls[tab.index],
                  child: _opened.contains(tab) ? _body(tab, loggedIn) : const SizedBox(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(CommunityTab tab, bool loggedIn) => switch (tab) {
    CommunityTab.home => const CommunityHomePage(),
    _ when !loggedIn => const GuestView(GuestTab.community),
    CommunityTab.boards => CommunityGate(builder: (_) => CommunityFeed(searching: _searching)),
    CommunityTab.activity => CommunityGate(builder: (_) => const CommunityNotifications()),
  };
}
