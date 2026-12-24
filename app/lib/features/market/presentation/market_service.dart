import '../../../router/service_shell.dart';
import '../../intro/presentation/widgets/guest_view.dart';
import 'market_chat.dart';
import 'pages/market_home_page.dart';
import 'pages/my_trades_page.dart';

/// 장터 서비스의 이름과 하단 메뉴.
const marketService = Service(
  name: '장터',
  tabs: [
    ServiceTab(
      label: '홈',
      icon: 'assets/icons/home.svg',
      path: '/market',
      page: MarketHomePage(),
      guest: GuestTab.market,
    ),
    ServiceTab(
      label: '내 거래',
      icon: 'assets/icons/market.svg',
      path: '/market/mine',
      page: MyTradesPage(),
      guest: GuestTab.market,
    ),
    ...marketChatTabs,
  ],
);
