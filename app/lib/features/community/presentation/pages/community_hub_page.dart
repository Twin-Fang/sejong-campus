import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/tab_scroll.dart';
import '../../../../router/routes/chat_routes.dart' show chatServiceOf;
import '../../../chat/presentation/pages/chats_page.dart';
import '../../../chat/presentation/providers/chat_rooms_provider.dart';
import '../../../feed/presentation/feed_labels.dart';
import '../../../feed/presentation/feed_tone.dart';
import '../../../feed/presentation/pages/feed_tab_page.dart';
import '../../../feed/presentation/providers/feed_data_providers.dart';
import '../../../feed/presentation/start_upload.dart';
import '../../../feed/presentation/widgets/feed_bar.dart';
import '../../../intro/presentation/widgets/guest_view.dart';
import '../../../menu/presentation/widgets/menu_button.dart';
import '../community_tab.dart';
import '../providers/community_data_providers.dart';
import '../widgets/community_feed.dart';
import '../widgets/community_gate.dart';
import 'community_home_page.dart';

const _personPath = 'M12 5a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7M5 20a7 7 0 0 1 14 0';
const _searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM15.5 15.5 20 20';

/// 본체의 갈래인 커뮤니티. 하단 메뉴가 고른 [tab]의 화면을 보인다. 메뉴는 본체의 틀이 그린다.
class CommunityHubPage extends ConsumerStatefulWidget {
  const CommunityHubPage({super.key, required this.tab, this.space, this.boardId});

  final CommunityTab tab;

  /// 게시판 탭에서 처음 고를 공간과 게시판.
  final String? space;
  final String? boardId;

  @override
  ConsumerState<CommunityHubPage> createState() => _CommunityHubPageState();
}

class _CommunityHubPageState extends ConsumerState<CommunityHubPage> {
  bool _searching = false;

  /// 한 번이라도 연 탭. 처음 열 때 받고, 그 뒤로는 보던 자리를 남긴다.
  late final _opened = {widget.tab};

  @override
  void didUpdateWidget(CommunityHubPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab != widget.tab) _opened.add(widget.tab);
  }

  void _refetch() {
    refreshCommunityHome(ref);
    // 보던 자리가 남게 오래된 것만 다시 받는다. 받지 못하면 보던 것을 그대로 둔다
    if (ref.exists(feedListProvider(feedQuery))) {
      ref.read(feedListProvider(feedQuery).notifier).refreshIfOld().ignore();
    }
    ref.invalidate(hasUnreadChatProvider);
  }

  void _onReturn() {
    _refetch();
    // 주소가 바뀐 뒤의 탭이어야 한다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_opened.contains(widget.tab)) setState(() => _opened.add(widget.tab));
    });
  }

  // 채팅 목록은 실시간 연결을 잡고 있어 커뮤니티에서 나가면 닫는다
  void _onLeave() => setState(() => _opened.remove(CommunityTab.chat));

  @override
  Widget build(BuildContext context) {
    final tab = widget.tab;
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    return RefetchOnReturn(
      path: CommunityTab.home.path,
      onReturn: _onReturn,
      onLeave: _onLeave,
      child: PrimaryScrollController(
        controller: tabScroll(tab.path),
        child: Scaffold(
          appBar: tab == CommunityTab.feed
              ? FeedBar(child: _bar(context, tab, loggedIn))
              : _bar(context, tab, loggedIn),
          // 탭마다 따로 두어야 상태 막대나 켜진 탭을 눌렀을 때 보고 있는 탭만 맨 위로 간다
          body: IndexedStack(
            index: tab.index,
            children: [
              for (final tab in CommunityTab.values)
                PrimaryScrollController(
                  controller: tabScroll(tab.path),
                  child: _opened.contains(tab) ? _body(tab, loggedIn) : const SizedBox(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  AppBar _bar(BuildContext context, CommunityTab tab, bool loggedIn) {
    final isFeed = tab == CommunityTab.feed, consented = ref.watch(consentedProvider);
    return AppBar(
      titleSpacing: AppSpace.s20,
      toolbarHeight: isFeed ? feedBarHeight : null,
      centerTitle: isFeed ? true : null,
      leadingWidth: isFeed ? 62 : null,
      leading: isFeed && consented
          ? Padding(
              padding: const EdgeInsets.only(left: AppSpace.s14),
              child: IconButton(
                tooltip: '사진 올리기',
                onPressed: () => chooseUpload(context, ref),
                icon: const LineIcon(FeedGlyph.plus, color: FeedTone.ink),
              ),
            )
          : null,
      title: Semantics(header: true, child: Text(tab.label, style: Theme.of(context).textTheme.headlineSmall)),
      actions: [
        if (tab == CommunityTab.chat) ...[
          if (loggedIn) ...const [FriendsButton(), NewTeamChatButton()],
        ] else if (consented)
          const _ActivityButton(),
        if (tab == CommunityTab.boards && consented)
          IconButton(
            tooltip: _searching ? '검색 닫기' : '글 검색',
            onPressed: () => setState(() => _searching = !_searching),
            icon: LineIcon(_searching ? closePath : _searchPath),
          ),
        const MenuButton(),
      ],
    );
  }

  Widget _body(CommunityTab tab, bool loggedIn) => switch (tab) {
    CommunityTab.home => const CommunityHomePage(),
    CommunityTab.chat =>
      loggedIn ? ChatsView(path: CommunityTab.home.path, serviceOf: chatServiceOf) : const GuestView(GuestTab.chat),
    _ when !loggedIn => const GuestView(GuestTab.community),
    CommunityTab.feed => CommunityGate(builder: (_) => const FeedTabPage()),
    CommunityTab.boards => CommunityGate(
      builder: (_) => CommunityFeed(searching: _searching, space: widget.space, boardId: widget.boardId),
    ),
  };
}

/// 내 활동을 여는 단추. 읽지 않은 알림이 있으면 점을 붙인다.
class _ActivityButton extends ConsumerWidget {
  const _ActivityButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasUnread = ref.watch(hasUnreadProvider);
    return IconButton(
      tooltip: hasUnread ? '내 활동, 읽지 않은 알림이 있어요' : '내 활동',
      onPressed: () => context.push('/community/activity'),
      icon: Badge(
        isLabelVisible: hasUnread,
        smallSize: 8,
        backgroundColor: context.colors.fgBrand,
        child: const LineIcon(_personPath),
      ),
    );
  }
}
