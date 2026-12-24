import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/notice_toast.dart';

final _webBase = Uri.parse('https://www.sejong-campus.chuseok22.com');

/// 바깥 주소를 앱 위에 뜨는 브라우저로 연다. 닫으면 보던 화면이 그대로 있다. http와 https만 열고, 열지 못하면 false다.
Future<bool> openWebLink(String url) => _open(url, LaunchMode.inAppBrowserView);

/// 스토어처럼 다른 앱이 받아야 하는 주소를 앱 밖에서 연다. 열지 못하면 false다.
Future<bool> openOutsideApp(String url) => _open(url, LaunchMode.externalApplication);

Future<bool> _open(String url, LaunchMode mode) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) return false;
  try {
    final opened = await launchUrl(uri, mode: mode);
    // iOS는 페이지가 다 뜨기 전에 창을 닫아도 false를 준다. 열지 못하면 예외가 난다
    return opened || (mode == LaunchMode.inAppBrowserView && defaultTargetPlatform == TargetPlatform.iOS);
  } on PlatformException {
    return false;
  }
}

/// 우리 웹의 화면을 연다. 열지 못하면 false다.
Future<bool> openWebPage(String url) => openWebLink(_webBase.resolve(url).toString());

/// 우리 웹의 화면을 앱 위에 뜨는 브라우저로 연다. [url]이 /로 시작하면 웹 주소를 앞에 붙인다. 열지 못하면 알린다.
Future<void> openOnWeb(BuildContext context, String url) async {
  if (await openWebPage(url)) return;
  if (context.mounted) showErrorNotice(context, '지금은 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
}
