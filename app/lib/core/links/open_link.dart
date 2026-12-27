import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/notice_toast.dart';

const _ourHost = 'www.sejong-campus.chuseok22.com';

// 웹과 앱의 주소가 다른 화면. 앱에서는 다른 화면으로 읽히거나 없는 주소다
const _webPaths = {
  '/community/boards': '/community?tab=boards',
  '/community/mine': '/community/activity',
  '/community/mine?tab=gather': '/community/activity?tab=gather',
  '/community?tab=activity': '/community/activity',
  '/classrooms/reading': '/reading-rooms',
  '/me#grades': '/study/grades',
  '/me#credit': '/credit',
  '/me#account': '/settings',
};

final _invite = RegExp(
  '${RegExp.escape(webUrl(''))}(/meets/join\\?code=[A-Za-z0-9_-]+|/games/rooms/[0-9a-f-]{36}(?![0-9A-Za-z-]))',
);
final _gameRoomPath = RegExp(r'^/games/rooms/[0-9a-f-]{36}$');
const _adminHome = '/admin';
final _feedPath = RegExp('^/community/(feed|stories)/');

/// QR과 초대 링크에 담는 우리 서비스의 주소. [path]는 서버가 준 화면의 주소다.
String webUrl(String path) => 'https://$_ourHost$path';

/// 글에서 우리 약속의 초대 링크와 미니게임 방의 링크만 나눈다. 링크인 조각에는 앱 화면의 주소([path])가 있다.
List<({String text, String? path})> splitInvites(String text) {
  final parts = <({String text, String? path})>[];
  text.splitMapJoin(
    _invite,
    onMatch: (match) {
      parts.add((text: match[0]!, path: match[0]!.substring(webUrl('').length)));
      return '';
    },
    onNonMatch: (rest) {
      if (rest.isNotEmpty) parts.add((text: rest, path: null));
      return '';
    },
  );
  return parts;
}

/// 우리 QR(친구, 팀 채팅방과 약속과 동아리의 초대)이면 그 화면의 주소를 준다. 다른 QR이면 null이다.
Uri? readOurQr(String text) {
  final uri = Uri.tryParse(text);
  final isOurs =
      uri != null &&
      uri.host == _ourHost &&
      const {'/friends/add', '/chat/join', '/meets/join', '/clubs/join'}.contains(uri.path) &&
      (uri.queryParameters['code'] ?? '').isNotEmpty;
  return isOurs ? Uri(path: uri.path, queryParameters: {'code': uri.queryParameters['code']}) : null;
}

/// 우리 미니게임 방의 QR이면 그 화면의 주소를 준다. 다른 QR이면 null이다.
String? readGameQr(String text) {
  final uri = Uri.tryParse(text);
  return uri != null && uri.host == _ourHost && _gameRoomPath.hasMatch(uri.path) ? uri.path : null;
}

/// 우리 초대나 미니게임 방의 링크면 그 화면의 주소를 준다. 동아리는 가입 신청의 결과를 보는 주소(club)도 있다. 다른 주소면 null이다.
Uri? readInvite(Uri uri) {
  final club = uri.queryParameters['club'] ?? '';
  if (uri.host == _ourHost && uri.path == '/clubs/join' && club.isNotEmpty) {
    return Uri(path: uri.path, queryParameters: {'club': club});
  }
  final room = readGameQr('$uri');
  return room == null ? readOurQr('$uri') : Uri(path: room);
}

/// 우리 서비스의 주소면 앱 화면으로 가고, 바깥 주소면 앱 위에 뜨는 브라우저로 연다. 브라우저를 닫으면 보던 화면이 그대로 있다.
/// 열지 못하면 알리고 false를 준다.
Future<bool> openLink(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  final isOurs =
      uri != null && (uri.host == _ourHost || !uri.hasScheme && !uri.hasAuthority && uri.path.startsWith('/'));
  final opened = isOurs
      ? openScreen(
          GoRouter.of(context),
          // 앱은 # 뒤를 쓰지 않는다. 바꿀 주소가 없으면 떼고 연다
          _webPaths['${uri.path}#${uri.fragment}'] ??
              '${Uri(path: uri.path.isEmpty ? '/' : uri.path, query: uri.hasQuery ? uri.query : null)}',
        )
      : await _open(url, uri?.scheme == 'mailto' ? LaunchMode.externalApplication : LaunchMode.inAppBrowserView);
  if (!opened && context.mounted) showErrorNotice(context, '지금은 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
  return opened;
}

/// 앱에 있는 화면이면 연다. 없으면 false다.
/// [behind]는 커뮤니티에 들어가며 열 때 뒤로 가면 나올 화면이다.
bool openScreen(GoRouter router, String path, {String? behind}) {
  final location = _webPaths[path] ?? path;
  final found = router.configuration.findMatch(Uri.parse(location));
  if (found.isError) return false;
  // 이미 보고 있는 화면(채팅방, 초대)이면 또 쌓지 않는다
  final shown = router.routerDelegate.currentConfiguration.lastOrNull;
  if (shown?.matchedLocation == location) return true;
  if (shown is ImperativeRouteMatch && '${shown.matches.uri}' == location) return true;
  // 사진과 스토리는 커뮤니티 안의 화면이라, 바깥에서 열면 커뮤니티의 피드에 들어간 뒤에 연다
  if (_feedPath.hasMatch(location) && router.routerDelegate.currentConfiguration.uri.path != '/community') {
    router.go('/community?tab=feed');
    // 옮겨 간 뒤에 쌓아야 그 위에 놓인다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (behind != null) router.push(behind);
      router.push(location);
    });
    return true;
  }
  // 관리 화면은 뒤로 가면 관리의 첫 화면이 나오게 그 위에 쌓는다
  if (location.startsWith('$_adminHome/') &&
      !router.routerDelegate.currentConfiguration.matches.any((match) => match.matchedLocation == _adminHome)) {
    router.push(_adminHome);
  }
  // 하단 메뉴의 탭은 위에 쌓지 않고 옮겨 간다
  found.matches.first is ShellRouteMatch ? router.go(location) : router.push(location);
  return true;
}

/// 초대에서 들어간 화면으로 바꾼다. 그 화면에서 초대 링크를 눌렀으면 또 쌓지 않고 돌아간다.
void openInvited(BuildContext context, String location) {
  final matches = GoRouter.of(context).routerDelegate.currentConfiguration.matches;
  final isBehind = matches.length > 1 && matches[matches.length - 2].matchedLocation == location;
  isBehind ? context.pop() : context.pushReplacement(location);
}

/// 스토어처럼 다른 앱이 받아야 하는 주소를 앱 밖에서 연다. 열지 못하면 false다.
Future<bool> openOutsideApp(String url) => _open(url, LaunchMode.externalApplication);

Future<bool> _open(String url, LaunchMode mode) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !const {'http', 'https', 'mailto'}.contains(uri.scheme)) return false;
  try {
    final opened = await launchUrl(uri, mode: mode);
    // iOS는 페이지가 다 뜨기 전에 창을 닫아도 false를 준다. 열지 못하면 예외가 난다
    return opened || (mode == LaunchMode.inAppBrowserView && defaultTargetPlatform == TargetPlatform.iOS);
  } on PlatformException {
    return false;
  }
}
