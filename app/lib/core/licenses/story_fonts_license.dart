import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 스토리에 쓰는 글꼴 10개의 저작권 표시와 라이선스(OFL). 라이선스 화면을 열 때만 읽는다.
Stream<LicenseEntry> storyFontsLicense() async* {
  yield LicenseEntryWithLineBreaks(const [
    '스토리 글꼴',
  ], await rootBundle.loadString('assets/story/fonts/OFL.txt', cache: false));
}
