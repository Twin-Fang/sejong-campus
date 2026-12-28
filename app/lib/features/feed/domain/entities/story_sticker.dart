import 'feed_member.dart';

/// 눌러서 답하는 스티커. 이름은 서버의 StickerType과 같다. [limit]은 한 스토리에 얹을 수 있는 수다.
enum StickerType {
  mention('언급', 10),
  link('링크', 3),
  poll('설문', 1),
  question('질문', 1),
  reaction('공감', 1),
  slider('이모지 막대', 1);

  const StickerType(this.label, this.limit);

  final String label;
  final int limit;
}

/// 스티커의 자리. [x]와 [y]는 가운데이고 [width], [height]와 함께 사진에 대한 비율이다.
/// [rotation]은 시계 방향의 각도, [style]은 화면이 정하는 모양의 번호다.
typedef StickerPlace = ({double x, double y, double width, double height, double rotation, int style});

/// 올릴 스티커.
typedef StickerDraft = ({
  StickerType type,
  StickerPlace place,
  String text,
  List<String> options,
  String? emoji,
  String? url,
  String? memberId,
});

/// 답의 결과. [average]는 이모지 막대에만 있다.
typedef StickerResult = ({int count, List<int> optionCounts, double? average});

/// 스토리에 얹은, 눌러서 답하는 스티커.
class StorySticker {
  const StorySticker({
    required this.id,
    required this.type,
    required this.place,
    required this.mention,
    required this.text,
    required this.url,
    required this.emoji,
    required this.options,
    required this.answered,
    required this.myValue,
    required this.result,
  });

  final String id;
  final StickerType type;
  final StickerPlace place;

  /// 언급한 학생. me면 나다.
  final ({String memberId, String name, bool me})? mention;
  final String text;
  final String? url;
  final String? emoji;
  final List<String> options;
  final bool answered;

  /// 내가 고른 보기의 차례나 막대의 자리(0~100).
  final int? myValue;

  /// 공감은 늘, 설문과 막대는 답한 뒤나 내 스토리일 때, 질문은 내 스토리일 때만 있다.
  final StickerResult? result;

  /// 답이 모이는 것인지.
  bool get isAsked => type != StickerType.mention && type != StickerType.link;

  StorySticker withAnswer() => StorySticker(
    id: id,
    type: type,
    place: place,
    mention: mention,
    text: text,
    url: url,
    emoji: emoji,
    options: options,
    answered: true,
    myValue: myValue,
    result: result,
  );
}

/// 스티커에 온 답 하나. [value]는 설문과 막대, [content]는 질문에만 있다.
typedef StickerAnswer = ({String id, FeedMember member, int? value, String? content, DateTime createdAt});
