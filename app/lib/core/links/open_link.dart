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
  '/me/invite': '/credit/invite',
  '/me#account': '/settings',
  '/me#ai': '/settings/ai',
};

final _roomPath = RegExp(r'^/(?:games|quizzes)/rooms/[0-9a-f-]{36}$');
const _adminHome = '/admin';
// 링크로 주고받는 화면의 웹 주소. web/lib/share.ts, apple-app-site-association, AndroidManifest.xml과 같이 고친다
const _id = '[0-9a-f-]{36}';
final _sharedPath = RegExp(
  '^(?:/(?:notices|events|market|clubs|services|promotions|student-news|nearby|exams)/$_id'
  '|/community/(?:(?:feed|gather|accounts)/)?$_id'
  '|/graduate/(?:recruits/$_id|labs/[^/]+)'
  '|/reviews/[^/]+/[^/]+'
  r'|/(?:cafeteria|classrooms(?:/(?:study|lounge|reading))?|map|freshman|games(?:/(?:lunch|ladder|wheel))?))$',
);

/// 공유하지 않지만 웹의 "앱에서 열기"로 여는 화면. 앱 전용 주소로만 와서 위의 다른 목록에는 넣지 않는다.
const _openedPaths = {'/study-timer', '/study-timer/records'};
final _feedPath = RegExp('^/community/(feed|stories)/');

/// QR과 초대 링크에 담는 우리 서비스의 주소. [path]는 서버가 준 화면의 주소다.
String webUrl(String path) => 'https://$_ourHost$path';

// 글에서 주소를 찾는 규칙. 웹(web/lib/links.ts)과 같다
final _url = RegExp('https?://[^\\s<>"“”‘’]+', caseSensitive: false);
// 주소에 바로 붙여 쓴 조사. 앞이 한글이면 한글이 든 주소의 일부일 수 있어 그대로 둔다
final _particle = RegExp(
  r'(?<=[\w)\]}]|^https?://[^/]+/)(?:(?:에서|으로|에게|까지|부터|에|로)(?:는|도|만)?|이에요|예요|입니다|이랑|하고|이나|은|는|이|가|을|를|과|와|도|만|의|랑|나)$',
  caseSensitive: false,
);
// "a.com참고"처럼 도메인 끝에 붙은 한글
final _afterHost = RegExp(r'^(https?://[^\s/?#]*\.[a-z]{2,}(?::\d+)?)[가-힣][^/?#]*$', caseSensitive: false);
final _punctuation = RegExp(r"[.,!?;:'…·~]+$");
const _pairs = {')': '(', ']': '[', '}': '{'};

/// 주소의 끝에 붙은 문장 부호, 짝이 없는 닫는 괄호, 조사를 뺀다.
String _trimUrl(String found) {
  var url = found.replaceFirstMapped(_afterHost, (match) => match[1]!);
  for (var before = ''; before != url;) {
    before = url;
    url = url.replaceFirst(_punctuation, '').replaceFirst(_particle, '');
    final last = url.substring(url.length - 1), open = _pairs[last];
    if (open != null && last.allMatches(url).length > open.allMatches(url).length) {
      url = url.substring(0, url.length - 1);
    }
  }
  return url;
}

/// 글을 주소와 나머지로 나눈다.
List<({String text, bool isUrl})> splitUrls(String text) {
  final parts = <({String text, bool isUrl})>[];
  var from = 0;
  for (final match in _url.allMatches(text)) {
    final url = _trimUrl(match[0]!);
    if (Uri.tryParse(url)?.host.isEmpty ?? true) continue;
    if (match.start > from) parts.add((text: text.substring(from, match.start), isUrl: false));
    parts.add((text: url, isUrl: true));
    from = match.start + url.length;
  }
  if (from < text.length) parts.add((text: text.substring(from), isUrl: false));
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

/// 우리 미니게임이나 퀴즈 방의 QR이면 그 화면의 주소를 준다. 다른 QR이면 null이다.
String? readRoomQr(String text) {
  final uri = Uri.tryParse(text);
  return uri != null && uri.host == _ourHost && _roomPath.hasMatch(uri.path) ? uri.path : null;
}

/// 우리 초대(가입 초대는 /invite)나 미니게임, 퀴즈 방의 링크면 그 화면의 주소를 준다. 동아리는 가입 신청의 결과를 보는 주소(club)도 있다. 다른 주소면 null이다.
Uri? readInvite(Uri uri) {
  final club = uri.queryParameters['club'] ?? '';
  if (uri.host == _ourHost && uri.path == '/clubs/join' && club.isNotEmpty) {
    return Uri(path: uri.path, queryParameters: {'club': club});
  }
  final code = uri.queryParameters['code'] ?? '';
  if (uri.host == _ourHost && uri.path == '/invite' && code.isNotEmpty) {
    return Uri(path: uri.path, queryParameters: {'code': code});
  }
  final room = readRoomQr('$uri');
  return room == null ? readOurQr('$uri') : Uri(path: room);
}

/// 링크로 주고받는 화면이면 그 주소를 준다. 건물을 고른 지도와 빈 강의실만 ? 뒤를 남긴다.
Uri? _readShared(Uri uri) {
  if (!_sharedPath.hasMatch(uri.path)) return null;
  final building = uri.queryParameters['building'];
  return Uri(path: uri.path, queryParameters: building == null ? null : {'building': building});
}

/// 다른 앱에서 받은 링크가 여는 화면의 주소. 앱 전용 주소(sejongcampus://open/웹 주소)도 같이 읽는다. 열지 않는 링크면 null이다.
Uri? readLink(Uri uri) {
  final web = uri.scheme == 'sejongcampus' && uri.host == 'open' ? uri.replace(scheme: 'https', host: _ourHost) : uri;
  if (web.host != _ourHost) return null;
  return _openedPaths.contains(web.path) ? Uri(path: web.path) : readInvite(web) ?? _readShared(web);
}

/// 앱에서 보는 화면을 다른 사람에게 보낼 주소. 본인만 보는 화면처럼 공유하지 않는 화면이면 null이다.
String? shareUrl(Uri location) {
  // 열람실은 웹과 주소가 다르고, 열람실 하나는 웹에 화면이 없어 목록으로 보낸다
  final path = location.path.startsWith('/reading-rooms') ? '/classrooms/reading' : location.path;
  final shared = _readShared(location.replace(path: path));
  return shared == null ? null : webUrl('$shared');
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
