import '../core/widgets/app_tab_bar.dart';
import '../features/auth/domain/entities/avatar.dart';
import '../features/community/presentation/community_tab.dart';

/// 하단 탭의 화면들. 라우터의 갈래와 같은 순서이고, 오른쪽에 질문 단추가 따로 놓인다.
const places = [
  (path: '/', label: '홈', icon: 'assets/icons/tab_home.svg'),
  (path: '/study', label: '수업', icon: 'assets/icons/tab_study.svg'),
  (path: '/community', label: '커뮤니티', icon: 'assets/icons/tab_community.svg'),
  (path: '/me', label: '내 정보', icon: 'assets/icons/tab_person.svg'),
];

/// 본체와 커뮤니티로 옮겨 갈 때 알리는 이름과 그림.
const homeName = '세종캠퍼스';
final homeIcon = Avatar.gate.asset;
final communityPlace = places.firstWhere((place) => place.path == CommunityTab.home.path);

/// 하단 메뉴의 모습. [hasBack]이면 왼쪽에 ←, 아니면 오른쪽에 질문 단추가 있다.
typedef AppMenu = ({List<AppTab> tabs, int index, bool hasBack});

/// 본체의 [uri]에서 보이는 메뉴. 커뮤니티는 자기 메뉴가 있다.
AppMenu menuOf(Uri uri, {required bool hasNewChat}) {
  if (uri.path == CommunityTab.home.path) {
    return (
      tabs: [
        for (final tab in CommunityTab.values)
          (label: tab.label, icon: tab.icon, path: tab.path, hasBadge: tab == CommunityTab.chat && hasNewChat),
      ],
      index: CommunityTab.of(uri).index,
      hasBack: true,
    );
  }
  return (
    tabs: [for (final place in places) (label: place.label, icon: place.icon, path: place.path, hasBadge: false)],
    index: places.indexWhere((place) => place.path == uri.path),
    hasBack: false,
  );
}
