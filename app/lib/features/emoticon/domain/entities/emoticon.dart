/// 이모티콘 그림 하나. [name]은 화면 낭독기가 읽는 이름이다.
typedef Emoticon = ({String id, String name, String url});

/// 둘러보는 순서. 이름을 대문자로 바꾸면 서버의 코드다.
enum EmoticonSort {
  fresh('NEW', '새로 나온 순서'),
  popular('POPULAR', '많이 받은 순서');

  const EmoticonSort(this.code, this.label);

  final String code;
  final String label;
}

/// 둘러볼 때 보이는 묶음. [isDefault]면 받지 않아도 모두가 쓴다.
typedef EmoticonPackSummary = ({
  String id,
  String name,
  String maker,
  String? coverUrl,
  bool isDefault,
  bool isReceived,
});

typedef EmoticonPackPage = ({List<EmoticonPackSummary> packs, int total});

class EmoticonPack {
  const EmoticonPack({
    required this.id,
    required this.name,
    required this.summary,
    required this.maker,
    required this.isDefault,
    required this.isReceived,
    required this.isReceivable,
    required this.emoticons,
  });

  final String id;
  final String name;
  final String summary;
  final String maker;
  final bool isDefault;
  final bool isReceived;

  /// 거짓이면 내려간 묶음이라 새로 받을 수 없다. 이미 받은 학생은 계속 쓴다.
  final bool isReceivable;

  /// 맨 앞이 대표 그림이다.
  final List<Emoticon> emoticons;
}

/// 신청한 묶음의 상태. 이름을 대문자로 바꾸면 서버의 코드다.
enum EmoticonStatus {
  pending('확인을 기다려요'),
  rejected('돌려보냈어요'),
  approved('공개하고 있어요'),
  closed('내렸어요'),
  blocked('지금은 쓸 수 없어요');

  const EmoticonStatus(this.label);

  final String label;

  /// 공개하기 전이라 고치거나 지울 수 있다.
  bool get isWaiting => this == pending || this == rejected;
}

/// 내가 만들어 신청한 묶음.
class MyEmoticonPack {
  const MyEmoticonPack({
    required this.id,
    required this.name,
    required this.summary,
    required this.maker,
    required this.status,
    required this.receivedCount,
    required this.emoticons,
    this.rejectReason,
  });

  final String id;
  final String name;
  final String summary;
  final String maker;
  final EmoticonStatus status;
  final String? rejectReason;
  final int receivedCount;
  final List<Emoticon> emoticons;
}

/// 신청에 넣을 그림. 이미 있는 그림이면 [id]가, 새로 올린 그림이면 [fileId]가 있다.
typedef EmoticonDraftItem = ({String? id, String? fileId, String name, String url});

/// 신청하거나 고칠 때 보내는 값. 동의 두 가지를 받은 뒤에만 보낸다.
typedef EmoticonPackDraft = ({String name, String summary, String maker, List<EmoticonDraftItem> items});
