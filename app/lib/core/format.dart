/// 반올림해서 세 자리마다 쉼표를 찍는다. 점수와 크레딧에 쓴다.
String commaText(num value) => '${value.round()}'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

/// 파일 크기. 웹(web/lib/attachments.ts)의 sizeLabel과 같다.
String sizeLabel(int bytes) => bytes < 1024 * 1024
    ? '${(bytes / 1024).round().clamp(1, 1024)}KB'
    : '${(bytes / 1024 / 1024).toStringAsFixed(1)}MB';
