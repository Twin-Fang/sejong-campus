import '../domain/entities/document_block.dart';

final _token = RegExp(r'<(/?)(\w+)([^>]*)>|([^<]+)');
final _attribute = RegExp(r'([\w-]+)="([^"]*)"');

const _kinds = {
  'h1': BlockKind.title,
  'h2': BlockKind.heading,
  'h3': BlockKind.subheading,
  'p': BlockKind.paragraph,
  'li': BlockKind.item,
  'td': BlockKind.cell,
};

/// 앱에 담아 둔 문서(assets/documents)를 읽는다. 그 문서에 나오는 태그만 안다.
/// 표의 머리줄은 칸마다 적힌 data-label과 같아 따로 두지 않는다.
List<DocumentBlock> parseDocument(String html) {
  final blocks = <DocumentBlock>[];
  var texts = <DocumentText>[];
  var attributes = const <String, String>{};
  String? href, anchor;
  int? number;
  var isBold = false, isFirst = false;
  for (final match in _token.allMatches(html)) {
    if (match[4] case final text?) {
      texts.add((text: _decode(text), isBold: isBold, href: href));
      continue;
    }
    final isEnd = match[1] == '/', tag = match[2]!;
    final found = {for (final one in _attribute.allMatches(match[3]!)) one[1]!: _decode(one[2]!)};
    switch (tag) {
      case 'b':
        isBold = !isEnd;
      case 'a':
        href = isEnd ? null : found['href'];
      case 'section':
        anchor = isEnd ? null : found['id'];
      case 'ol':
        number = isEnd ? null : 0;
      case 'tr':
        isFirst = true;
      case _ when _kinds.containsKey(tag) && !isEnd:
        texts = [];
        attributes = found;
      case _ when _kinds.containsKey(tag):
        final kind = _kinds[tag]!;
        if (kind == BlockKind.item && number != null) number++;
        blocks.add(
          DocumentBlock(
            attributes['class'] == 'lead' ? BlockKind.lead : kind,
            texts,
            label: switch (kind) {
              BlockKind.item => number == null ? '•' : '$number.',
              BlockKind.cell => attributes['data-label']!,
              _ => '',
            },
            anchor: kind == BlockKind.heading ? anchor : null,
            isFirst: isFirst,
          ),
        );
        if (kind == BlockKind.cell) isFirst = false;
        // 표의 머리줄처럼 덩어리 밖에 있는 글이 앞 덩어리에 붙지 않게 새로 담는다
        texts = [];
    }
  }
  return blocks;
}

String _decode(String text) => text.replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&amp;', '&');
