import '../../domain/entities/emoticon.dart';

/// 서버의 EmoticonResponse.
Emoticon emoticonFromJson(Map<String, dynamic> json) =>
    (id: json['id'] as String, name: json['name'] as String, url: json['url'] as String);

List<Emoticon> _emoticons(Map<String, dynamic> json) => [
  for (final row in (json['emoticons'] as List).cast<Map<String, dynamic>>()) emoticonFromJson(row),
];

/// 서버의 EmoticonPackSummaryResponse 한 쪽.
EmoticonPackPage emoticonPackPageFromJson(Map<String, dynamic> json) => (
  packs: [
    for (final row in (json['content'] as List).cast<Map<String, dynamic>>())
      (
        id: row['id'] as String,
        name: row['name'] as String,
        maker: row['maker'] as String,
        coverUrl: row['coverUrl'] as String?,
        isDefault: row['defaultPack'] as bool,
        isReceived: row['received'] as bool,
      ),
  ],
  total: (json['page'] as Map<String, dynamic>)['totalElements'] as int,
);

/// 서버의 EmoticonPackResponse.
EmoticonPack emoticonPackFromJson(Map<String, dynamic> json) => EmoticonPack(
  id: json['id'] as String,
  name: json['name'] as String,
  summary: json['summary'] as String,
  maker: json['maker'] as String,
  isDefault: json['defaultPack'] as bool,
  isReceived: json['received'] as bool,
  isReceivable: json['receivable'] as bool,
  emoticons: _emoticons(json),
);

/// 서버의 MyEmoticonPackResponse. 앱이 모르는 상태는 할 수 있는 일이 없는 것으로 본다.
MyEmoticonPack myEmoticonPackFromJson(Map<String, dynamic> json) => MyEmoticonPack(
  id: json['id'] as String,
  name: json['name'] as String,
  summary: json['summary'] as String,
  maker: json['maker'] as String,
  status: EmoticonStatus.values.asNameMap()[(json['status'] as String).toLowerCase()] ?? EmoticonStatus.blocked,
  rejectReason: json['rejectReason'] as String?,
  receivedCount: json['receivedCount'] as int,
  emoticons: _emoticons(json),
);

/// 서버의 EmoticonPackRequest.
Map<String, dynamic> emoticonPackRequestJson(EmoticonPackDraft draft) => {
  'name': draft.name,
  'summary': draft.summary,
  'maker': draft.maker,
  'emoticons': [
    for (final item in draft.items) {'id': item.id, 'fileId': item.fileId, 'name': item.name.trim()},
  ],
  'original': true,
  'keepable': true,
};
