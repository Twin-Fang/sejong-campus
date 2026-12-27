import '../../../router/service_shell.dart';
import '../../intro/presentation/widgets/guest_view.dart';
import '../../chat/domain/entities/chat.dart';
import '../../chat/presentation/providers/chat_rooms_provider.dart';
import 'market_chat.dart';
import 'pages/market_home_page.dart';
import 'pages/my_trades_page.dart';

/// 장터 서비스의 이름과 하단 메뉴.
final marketService = Service(
  name: '장터',
  icon: 'assets/icons/market.svg',
  tabs: [
    const ServiceTab(
      label: '홈',
      icon: 'assets/icons/tab_home.svg',
      path: '/market',
      page: MarketHomePage(),
      guest: GuestTab.market,
      hasOwnHeader: true,
    ),
    const ServiceTab(
      label: '내 거래',
      icon: 'assets/icons/tab_market.svg',
      path: '/market/mine',
      page: MyTradesPage(),
      guest: GuestTab.market,
      hasOwnHeader: true,
    ),
    ServiceTab(
      label: '채팅',
      icon: 'assets/icons/tab_chat.svg',
      path: marketChatPath,
      page: const MarketChatList(),
      guest: GuestTab.chat,
      isNew: hasNewChatProvider(ChatDomain.market),
    ),
  ],
);
