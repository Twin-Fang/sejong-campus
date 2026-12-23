import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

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
