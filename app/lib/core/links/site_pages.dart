import 'package:flutter/widgets.dart';

import '../widgets/notice_toast.dart';
import 'open_link.dart';

// 앱 소개와 방침 사이트 (gh-pages 브랜치). 웹의 web/lib/sitePages.ts와 같은 주소다
const _siteUrl = 'https://twin-fang.github.io/sejong-campus/';
const termsUrl = '${_siteUrl}terms/';
const privacyUrl = '${_siteUrl}privacy/';

/// 방침이나 약관 페이지를 앱 안에서 열고, 열지 못하면 알린다.
Future<void> openSitePage(BuildContext context, String url) async {
  if (!await openWebLink(url) && context.mounted) showErrorNotice(context, '페이지를 열지 못했어요');
}
