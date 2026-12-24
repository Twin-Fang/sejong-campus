/// 글에 붙인 사진이나 문서.
class Attachment {
  const Attachment({required this.id, required this.name, required this.contentType, required this.sizeBytes});

  final String id;
  final String name;
  final String contentType;
  final int sizeBytes;

  bool get isImage => contentType.startsWith('image/');
}
