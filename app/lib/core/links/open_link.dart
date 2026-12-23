import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/notice_snack_bar.dart';

final _webBase = Uri.parse('https://www.sejong-campus.chuseok22.com');

/// 바깥 주소를 브라우저로 연다. http와 https만 열고, 열지 못하면 false다.
Future<bool> openWebLink(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}

/// 우리 웹의 화면을 브라우저로 연다. [url]이 /로 시작하면 웹 주소를 앞에 붙인다. 열지 못하면 알린다.
Future<void> openOnWeb(BuildContext context, String url) async {
  if (await openWebLink(_webBase.resolve(url).toString())) return;
  if (context.mounted) showNotice(context, '지금은 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
}
