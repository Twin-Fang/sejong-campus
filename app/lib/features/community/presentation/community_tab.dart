import '../domain/entities/post.dart';

/// 커뮤니티의 하단 메뉴. 주소의 tab이 없으면 첫 화면이다.
enum CommunityTab {
  home('커뮤니티', 'assets/icons/tab_community.svg', '/community'),
  feed('피드', 'assets/icons/tab_feed.svg', '/community?tab=feed'),
  boards('게시판', 'assets/icons/tab_boards.svg', '/community?tab=boards'),
  chat('채팅', 'assets/icons/tab_chat.svg', '/community?tab=chat');

  const CommunityTab(this.label, this.icon, this.path);

  final String label;
  final String icon;
  final String path;

  static CommunityTab of(Uri uri) =>
      values.where((tab) => tab.name == uri.queryParameters['tab']).firstOrNull ?? CommunityTab.home;
}

/// 게시판 탭에서 그 게시판을 고른 주소. 글쓰기의 주소와 같은 이름을 쓴다.
String boardLocation(Board board) =>
    '${Uri(path: '/community', queryParameters: {'tab': CommunityTab.boards.name, 'space': board.space, 'board': board.id})}';
