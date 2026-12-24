import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../intro/presentation/widgets/guest_view.dart';
import '../../../menu/presentation/widgets/menu_button.dart';
import '../providers/community_data_providers.dart';
import '../widgets/community_feed.dart';
import '../widgets/community_gate.dart';

const _searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM15.5 15.5 20 20';
const _closePath = 'M7 7l10 10M17 7L7 17';
const _bellPath = 'M6.5 16.5V11a5.5 5.5 0 0 1 11 0v5.5l1.5 1.5H5ZM10.5 20.5h3';

/// 하단 탭의 커뮤니티. 게시판의 글을 모아 본다.
class CommunityHubPage extends ConsumerStatefulWidget {
  const CommunityHubPage({super.key});

  @override
  ConsumerState<CommunityHubPage> createState() => _CommunityHubPageState();
}

class _CommunityHubPageState extends ConsumerState<CommunityHubPage> {
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    final me = loggedIn ? ref.watch(meProvider) : null;
    final consented = me != null && !me.isReloading && (me.value?.communityConsented ?? false);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpace.s20,
        title: Semantics(header: true, child: Text('커뮤니티', style: Theme.of(context).textTheme.headlineSmall)),
        actions: [if (consented) ..._boardActions(), const MenuButton()],
      ),
      body: loggedIn
          ? CommunityGate(builder: (_) => CommunityFeed(searching: _searching))
          : const GuestView(GuestTab.community),
    );
  }

  List<Widget> _boardActions() {
    final unread = ref.watch(communityHeadProvider).value?.unread ?? 0;
    return [
      IconButton(
        tooltip: _searching ? '검색 닫기' : '글 검색',
        onPressed: () => setState(() => _searching = !_searching),
        icon: LineIcon(_searching ? _closePath : _searchPath),
      ),
      IconButton(
        tooltip: unread == 0 ? '알림함' : '알림함, 읽지 않은 알림 $unread개',
        onPressed: () => context.push('/community/notifications'),
        icon: Badge(
          isLabelVisible: unread > 0,
          smallSize: 9,
          backgroundColor: context.colors.fgBrand,
          child: const LineIcon(_bellPath),
        ),
      ),
    ];
  }
}
