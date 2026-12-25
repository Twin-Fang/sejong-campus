/// 커뮤니티의 하단 메뉴. 주소의 tab이 없으면 첫 화면이다.
enum CommunityTab {
  home('커뮤니티', 'assets/icons/community.svg', '/community'),
  feed('피드', 'assets/icons/feed.svg', '/community?tab=feed'),
  boards('게시판', 'assets/icons/boards.svg', '/community?tab=boards'),
  activity('내 활동', 'assets/icons/person.svg', '/community?tab=activity');

  const CommunityTab(this.label, this.icon, this.path);

  final String label;
  final String icon;
  final String path;

  static CommunityTab of(Uri uri) =>
      values.where((tab) => tab.name == uri.queryParameters['tab']).firstOrNull ?? CommunityTab.home;
}
