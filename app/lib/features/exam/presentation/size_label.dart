/// 파일 크기. 웹(web/lib/attachments.ts)의 sizeLabel과 같다.
String sizeLabel(int bytes) => bytes < 1024 * 1024
    ? '${(bytes / 1024).round().clamp(1, 1024)}KB'
    : '${(bytes / 1024 / 1024).toStringAsFixed(1)}MB';
