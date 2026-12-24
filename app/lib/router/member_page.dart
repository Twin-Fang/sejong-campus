import 'package:flutter/widgets.dart';

import '../core/network/session_store.dart';
import '../core/widgets/back_scaffold.dart';
import '../features/intro/presentation/widgets/guest_view.dart';

/// 탭이 아니면서 로그인해야 쓰는 화면. 보는 동안 로그인이 풀려도 그 자리에서 로그인을 안내한다.
Widget memberPage(SessionStore session, GuestTab guest, Widget page) => ListenableBuilder(
  listenable: session,
  builder: (_, _) => session.isLoggedIn ? page : BackScaffold(body: GuestView(guest)),
);

/// 하단 메뉴의 탭 하나. 로그인이 바뀌면 화면을 새로 만들어 앞 학생이 보던 상태를 남기지 않는다.
/// [guest]가 있으면 로그인해야 쓰는 탭이고, 로그인 전에는 그 예시를 보인다.
Widget tabPage(SessionStore session, Widget page, {GuestTab? guest}) => ListenableBuilder(
  listenable: session,
  builder: (_, _) =>
      KeyedSubtree(key: ValueKey(session.token), child: guest != null && !session.isLoggedIn ? GuestView(guest) : page),
);
