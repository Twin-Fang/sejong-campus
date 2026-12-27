import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/emoticon/presentation/pages/emoticon_applications_page.dart';
import '../../features/emoticon/presentation/pages/emoticon_form_page.dart';
import '../../features/emoticon/presentation/pages/emoticon_pack_page.dart';
import '../../features/emoticon/presentation/pages/emoticons_page.dart';
import '../../features/emoticon/presentation/pages/my_emoticons_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';

/// 채팅 이모티콘 화면의 주소. 모두 로그인해야 본다.
List<RouteBase> emoticonRoutes(SessionStore session) {
  GoRoute route(String path, Widget Function(GoRouterState state) page) =>
      GoRoute(path: path, builder: (_, state) => memberPage(session, GuestTab.emoticons, page(state)));
  return [
    route('/emoticons', (_) => const EmoticonsPage()),
    // 정해진 이름은 :id보다 먼저 둔다
    route('/emoticons/mine', (_) => const MyEmoticonsPage()),
    route('/emoticons/new', (_) => const EmoticonFormPage()),
    route('/emoticons/applications', (_) => const EmoticonApplicationsPage()),
    route('/emoticons/applications/:id/edit', (state) => EmoticonFormPage(id: state.pathParameters['id'])),
    route('/emoticons/:id', (state) => EmoticonPackPage(id: state.pathParameters['id']!)),
  ];
}
