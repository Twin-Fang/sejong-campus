import 'package:flutter/widgets.dart';

import '../core/network/session_store.dart';
import '../core/widgets/back_scaffold.dart';
import '../features/intro/presentation/widgets/guest_view.dart';

/// 탭이 아니면서 로그인해야 쓰는 화면. 보는 동안 로그인이 풀려도 그 자리에서 로그인을 안내한다.
Widget memberPage(SessionStore session, GuestTab guest, Widget page) => ListenableBuilder(
  listenable: session,
  builder: (_, _) => session.isLoggedIn ? page : BackScaffold(body: GuestView(guest)),
);
