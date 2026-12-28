import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../domain/entities/story_sticker.dart';
import 'story_art.dart';

// 웹의 web/lib/storySticker.ts, web/lib/story.ts의 drawSticker와 값과 그리는 방법이 같다. 고치면 함께 고친다

/// 스티커의 한 칸(pt)이 스토리 사진의 몇 칸인지. pt는 사진의 너비를 393으로 볼 때의 한 칸이다.
const askUnit = 1080 / 393;

const _ink = Color(0xFF0C1014);
const _white = Color(0xFFFFFFFF);

/// 언급과 링크의 높이와 가장 긴 너비.
const _pillHeight = 36.0, _pillMax = 300.0;

/// 설문: 가장자리와 보기 사이, 보기의 높이. 물음은 그 위의 띠에 있다.
const pollGap = 8.0, pollHeight = 48.0, pollStep = pollGap + pollHeight;

double pollOptionsHeight(int count) => count * pollStep + pollGap;

/// 이모지 막대: 이모지의 가운데가 [sliderFrom]에서 [sliderTo]까지 간다.
const sliderFrom = 33.5, sliderTo = 204.0;
const sliderBelow = 78.0, sliderMiddle = 38.0, sliderEmoji = 52.0;

/// 질문: 얼굴이 카드 위로 [questionFace]만큼 나오고, 아래에 답 칸이 있다.
const questionFace = 22.0, questionTitle = 40.0, questionField = 49.0, questionEdge = 16.0, questionBottom = 15.0;
const askAnything = '무엇이든 물어보세요!';

typedef AskCard = ({Color head, Color headText, Color body, Color text, Color field, Color fill, Color hint});

/// 카드의 색. 차례가 서버에 두는 style 번호다.
const _cards = <AskCard>[
  (
    head: _ink,
    headText: _white,
    body: _white,
    text: _ink,
    field: Color(0xFFF0F2F6),
    fill: Color(0xFFC9D4FF),
    hint: Color(0xFF737373),
  ),
  (
    head: Color(0xFF000000),
    headText: _white,
    body: Color(0xFF262626),
    text: _white,
    field: Color(0xFF3D3D3F),
    fill: Color(0xFF6B6B70),
    hint: Color(0xFFC7C7C7),
  ),
  (
    head: Color(0xFF8F0022),
    headText: _white,
    body: Color(0xFFC3002F),
    text: _white,
    field: Color(0xFFA30027),
    fill: Color(0xFF6E001A),
    hint: Color(0xFFFFD2D3),
  ),
  (
    head: Color(0xFF2437C4),
    headText: _white,
    body: Color(0xFF465DFF),
    text: _white,
    field: Color(0xFF3349E0),
    fill: Color(0xFF1F2FA8),
    hint: Color(0xFFDFE4FF),
  ),
  (
    head: _ink,
    headText: _white,
    body: Color(0xFFFFC840),
    text: _ink,
    field: Color(0xFFFFE08F),
    fill: Color(0xFFFF9F1A),
    hint: Color(0xFF5C4300),
  ),
];

/// 언급과 링크의 색. mark는 @와 고리다.
const _pills = <({Color body, Color text, Color mark})>[
  (body: _white, text: _ink, mark: Color(0xFFE40068)),
  (body: Color(0xFF262626), text: _white, mark: _white),
  (body: Color(0xFFC3002F), text: _white, mark: _white),
  (body: Color(0xFF465DFF), text: _white, mark: _white),
  (body: Color(0xFFFFC840), text: _ink, mark: _ink),
];

/// 공감의 바탕. 셋째는 바탕 없이 이모지가 커진다.
const _discs = <Color?>[_white, Color(0xFF262626), null];

/// 모르는 번호는 첫 모양으로 그린다.
T _styled<T>(List<T> styles, int style) => styles[style >= 0 && style < styles.length ? style : 0];

AskCard askCard(StickerType type, int style) {
  final card = _styled(_cards, style);
  // 질문의 답 칸은 흰 카드에서 더 진하다
  return type == StickerType.question && card == _cards.first
      ? (
          head: card.head,
          headText: card.headText,
          body: card.body,
          text: card.text,
          field: const Color(0xFFE0E0E0),
          fill: card.fill,
          hint: const Color(0xFF5E5E5E),
        )
      : card;
}

/// 질문 위의 얼굴. 학생은 캐릭터, 단체는 이름의 첫 글자다.
typedef AskFace = ({ui.Image? image, String letter, bool isPhoto});

/// 눌러서 답하는 스티커. 사진에 합치지 않고 화면에서 그린다.
class AskLook extends StoryLook {
  AskLook(
    this.type, {
    this.style = 0,
    this.text = '',
    this.options = const [],
    this.emoji = '',
    this.url = '',
    this.name = '',
    this.memberId,
    this.face,
    this.isAnswered = false,
    this.myValue,
    this.result,
    this.value,
    this.filled = 1,
  });

  /// 서버의 값에서 그릴 것을 만든다. [value]는 끄는 중인 막대의 자리, [filled]는 결과가 차오른 만큼(0~1)이다.
  factory AskLook.of(StorySticker sticker, AskFace? face, {double? value, double filled = 1}) => AskLook(
    sticker.type,
    style: sticker.place.style,
    text: sticker.text,
    options: sticker.options,
    emoji: sticker.emoji ?? '',
    url: sticker.url ?? '',
    name: sticker.mention?.name ?? '',
    memberId: sticker.mention?.memberId,
    face: face,
    isAnswered: sticker.answered,
    myValue: sticker.myValue,
    result: sticker.result,
    value: value,
    filled: filled,
  );

  final StickerType type;
  final int style;
  final String text;
  final List<String> options;
  final String emoji;
  final String url;
  final String name;
  final String? memberId;
  final AskFace? face;
  final bool isAnswered;
  final int? myValue;
  final StickerResult? result;
  final double? value;
  final double filled;

  int get styles => type == StickerType.reaction ? _discs.length : _cards.length;

  AskLook copyWith({
    int? style,
    String? text,
    List<String>? options,
    String? emoji,
    String? url,
    String? name,
    String? memberId,
    AskFace? face,
  }) => AskLook(
    type,
    style: style ?? this.style,
    text: text ?? this.text,
    options: options ?? this.options,
    emoji: emoji ?? this.emoji,
    url: url ?? this.url,
    name: name ?? this.name,
    memberId: memberId ?? this.memberId,
    face: face ?? this.face,
  );

  AskLook get restyled => copyWith(style: (style + 1) % styles);

  @override
  String get label =>
      '${type.label} ${[name, text, emoji, hostOf(url)].firstWhere((it) => it.isNotEmpty, orElse: () => '')}'.trim();

  /// 카드의 너비. 언급과 링크는 글에 따라 달라 null이다.
  static double? cardWidth(StickerType type) => switch (type) {
    StickerType.poll => 240,
    StickerType.question => 280,
    StickerType.slider => 238,
    StickerType.reaction => 112,
    _ => null,
  };

  /// 사진에 대한 너비와 높이에서 그릴 칸을 구한다. 카드는 너비로, 알약은 높이로 크기를 정한다.
  static Size boxOf(StorySticker sticker) {
    final card = cardWidth(sticker.type);
    final width = sticker.place.width * 393, height = sticker.place.height * 1920 / askUnit;
    return card == null ? Size(width * _pillHeight / height, _pillHeight) : Size(card, height * card / width);
  }

  String get _pillText => type == StickerType.mention
      ? name
      : text.isEmpty
      ? hostOf(url)
      : text;

  double get _pillMark => type == StickerType.mention ? 17 : 23;

  /// 키우기 전의 크기(pt).
  late final Size box = switch (type) {
    StickerType.mention || StickerType.link => Size(
      // 보는 기기의 글꼴이 조금 넓어도 글이 잘리지 않게 2를 더 둔다
      min(_pillMax, 22 + _pillMark + _textOf(_pillText, 18, FontWeight.w600, _ink).width),
      _pillHeight,
    ),
    StickerType.reaction => const Size.square(112),
    StickerType.question => Size(280, questionFace + questionTitle + _titleHeight + 79),
    StickerType.slider => Size(238, (text.isEmpty ? 0 : _titleHeight + 17) + sliderBelow),
    StickerType.poll => Size(240, (text.isEmpty ? 0 : _titleHeight + 31) + pollOptionsHeight(options.length)),
  };

  double get _titleHeight => text.isEmpty ? 0 : askLines(type, text).length * askTitle(type).$2;

  @override
  Size get size => box * askUnit;

  @override
  void paint(Canvas canvas) {
    canvas.scale(askUnit);
    paintIn(canvas, box);
  }

  /// 가운데가 원점인 [box](pt) 안에 그린다. 칸이 기준이라 글이 넘치면 글자를 줄인다.
  void paintIn(Canvas canvas, Size box) {
    final at = Rect.fromCenter(center: Offset.zero, width: box.width, height: box.height);
    switch (type) {
      case StickerType.mention || StickerType.link:
        _paintPill(canvas, at);
      case StickerType.poll:
        _paintPoll(canvas, at);
      case StickerType.question:
        _paintQuestion(canvas, at);
      case StickerType.reaction:
        _paintReaction(canvas, at);
      case StickerType.slider:
        _paintSlider(canvas, at);
    }
  }

  void _paintPill(Canvas canvas, Rect box) {
    final color = _styled(_pills, style);
    _block(canvas, color.body, box, 9);
    if (type == StickerType.mention) {
      _line(canvas, '@', 18, FontWeight.w600, color.mark, Offset(box.left + 10, 0));
    } else {
      canvas
        ..save()
        ..translate(box.left + 10, -9)
        // 24 칸에 그린 고리를 18 크기로 줄인다
        ..scale(.75)
        ..drawPath(_chain, _pen(color == _pills.first ? const Color(0xFF029AF7) : color.mark, 2.6))
        ..restore();
    }
    final room = box.width - 20 - _pillMark, letters = _pillText.characters;
    var shown = _textOf(_pillText, 18, FontWeight.w600, color.text);
    // 다른 기기의 글꼴로 정한 너비라 조금 모자랄 수 있다. 먼저 줄여 보고 그래도 길면 끝을 …로 줄인다
    for (var size = 17.0; size >= 16 && shown.width > room + 1; size--) {
      shown = _textOf(_pillText, size, FontWeight.w600, color.text);
    }
    if (shown.width > room + 1) shown = _textOf(_pillText, 18, FontWeight.w600, color.text);
    for (var count = letters.length - 1; count > 0 && shown.width > room + 1; count--) {
      shown = _textOf('${letters.take(count)}…', 18, FontWeight.w600, color.text);
    }
    shown.paint(canvas, Offset(box.left + 10 + _pillMark, -shown.height / 2));
  }

  void _paintPoll(Canvas canvas, Rect box) {
    final color = askCard(type, style),
        top = box.bottom - pollOptionsHeight(options.length),
        total = result?.count ?? 0;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(box, const Radius.circular(22)))
      ..drawRect(box, Paint()..color = color.body);
    if (text.isNotEmpty) {
      canvas.drawRect(Rect.fromLTRB(box.left, box.top, box.right, top), Paint()..color = color.head);
      _title(canvas, color.headText, box, box.top, top, top - box.top - 31);
    }
    canvas.restore();
    for (final (index, option) in options.indexed) {
      final row = Rect.fromLTWH(
        box.left + pollGap,
        top + pollGap + index * pollStep,
        box.width - pollGap * 2,
        pollHeight,
      );
      final percent = sharePercent(result?.optionCounts.elementAtOrNull(index) ?? 0, total);
      _block(canvas, color.field, row, 24);
      if (percent > 0) {
        canvas
          ..save()
          ..clipRRect(RRect.fromRectAndRadius(row, const Radius.circular(24)))
          ..drawRect(row.topLeft & Size(row.width * percent * filled / 100, row.height), Paint()..color = color.fill)
          ..restore();
      }
      final isMine = isAnswered && myValue == index;
      _paragraph(
        canvas,
        option,
        Rect.fromLTWH(
          row.left + 16,
          row.center.dy - 18,
          row.width -
              32 -
              (result == null
                  ? 0
                  : isMine
                  ? 62
                  : 42),
          36,
        ),
        (14, 17.5, FontWeight.w600),
        color.text,
        isCentered: false,
      );
      if (result == null) continue;
      final share = _textOf('$percent%', 14, FontWeight.w600, color.text);
      share.paint(canvas, Offset(row.right - 16 - share.width, row.center.dy - share.height / 2));
      if (!isMine) continue;
      canvas.drawPath(
        Path()
          ..moveTo(row.right - 72, row.top + 24)
          ..lineTo(row.right - 68, row.top + 28)
          ..lineTo(row.right - 61, row.top + 20),
        _pen(color.text, 2.2),
      );
    }
  }

  void _paintQuestion(Canvas canvas, Rect box) {
    final color = askCard(type, style), top = box.top + questionFace;
    final field = Rect.fromLTWH(
      box.left + questionEdge,
      box.bottom - questionBottom - questionField,
      box.width - questionEdge * 2,
      questionField,
    );
    _block(canvas, color.body, Rect.fromLTRB(box.left, top, box.right, box.bottom), 10);
    // 캐릭터 그림의 바탕이 흰색이라 얼굴의 원은 늘 희다
    canvas.drawCircle(Offset(0, top), questionFace, Paint()..color = _white);
    if (face?.image case final image?) {
      // 사진은 원을 채우고, 캐릭터는 잘리지 않게 작게 담는다
      final isPhoto = face!.isPhoto, to = Rect.fromCircle(center: Offset(0, top), radius: isPhoto ? 19 : 14);
      canvas.save();
      if (isPhoto) canvas.clipPath(Path()..addOval(to));
      canvas
        ..drawImageRect(
          image,
          Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
          to,
          Paint()..filterQuality = FilterQuality.medium,
        )
        ..restore();
    } else {
      canvas.drawCircle(Offset(0, top), 19, Paint()..color = const Color(0xFFF0F2F6));
      _line(canvas, face?.letter ?? '', 18, FontWeight.w600, _ink, Offset(0, top), align: .5);
    }
    final from = top + questionTitle, to = field.top - 15;
    _title(canvas, color.text, box, from, to, to - from);
    _block(canvas, color.field, field, 8);
    final hint = switch (result?.count) {
      null => isAnswered ? '한 번 더 답하기' : '답을 적어 주세요',
      0 => '아직 답이 없어요',
      final count => '답 $count개 보기',
    };
    _line(canvas, hint, 14, FontWeight.w400, color.hint, field.center, align: .5);
  }

  void _paintReaction(Canvas canvas, Rect box) {
    final disc = _styled(_discs, style), count = result?.count ?? 0;
    if (disc != null) canvas.drawCircle(Offset.zero, box.width / 2, Paint()..color = disc);
    _emoji(canvas, emoji, disc == null ? 90 : 60, Offset(0, count > 0 ? -9 : 0));
    if (count == 0) return;
    final number = _textOf('$count', 13, FontWeight.w600, isAnswered ? _white : _ink);
    final spot = Rect.fromCenter(center: Offset(0, box.bottom - 20), width: max(28, number.width + 16), height: 20);
    final back = isAnswered
        ? const Color(0xFFE00034)
        : disc == _white
        ? const Color(0xFFE8EAEE)
        : _white;
    _block(canvas, back, spot, 10);
    number.paint(canvas, spot.center - number.size.center(Offset.zero));
  }

  void _paintSlider(Canvas canvas, Rect box) {
    final color = askCard(type, style), average = result?.average;
    double at(double value) => box.left + sliderFrom + (sliderTo - sliderFrom) * value / 100;
    // 평균이 보일 때는 카드의 크기를 그대로 두고 막대를 올리고 이모지를 줄여, 그 아래에 평균을 적는다
    final track = box.bottom - (average == null ? sliderMiddle : 46);
    final value = this.value ?? myValue?.toDouble() ?? average ?? 0;
    _block(canvas, color.body, box, 18);
    if (text.isNotEmpty) {
      final to = box.bottom - sliderBelow;
      _title(canvas, color.text, box, box.top + 17, to, to - box.top - 17);
    }
    _block(canvas, color.field, Rect.fromLTRB(at(0), track - 4.5, at(100), track + 4.5), 4.5);
    if (value > 0) _block(canvas, color.fill, Rect.fromLTRB(at(0), track - 4.5, at(value), track + 4.5), 4.5);
    // 평균이 내 자리와 겹치면 이모지가 위에 온다
    if (average != null && isAnswered) {
      canvas
        ..drawCircle(Offset(at(average), track), 7, Paint()..color = color.text)
        ..drawCircle(Offset(at(average), track), 4.5, Paint()..color = color.body);
    }
    _emoji(canvas, emoji, average == null ? sliderEmoji : 38, Offset(at(value), track));
    if (average == null) return;
    final x = at(average).clamp(box.left + 34, box.right - 34).toDouble();
    _line(canvas, '평균 ${average.round()}', 12, FontWeight.w600, color.text, Offset(x, box.bottom - 16), align: .5);
  }

  void _title(Canvas canvas, Color color, Rect box, double top, double bottom, double room) {
    final (size, line, weight) = askTitle(type);
    _paragraph(
      canvas,
      text,
      Rect.fromCenter(center: Offset(0, (top + bottom) / 2), width: box.width - 32, height: room),
      (size, line, weight),
      color,
    );
  }
}

/// 물음의 글자 크기, 줄 높이, 굵기.
(double, double, FontWeight) askTitle(StickerType type) =>
    type == StickerType.question ? (20, 24, FontWeight.w400) : (18, 22, FontWeight.w600);

/// 물음을 카드의 너비에서 나눈 줄.
List<String> askLines(StickerType type, String text) {
  final (size, _, weight) = askTitle(type);
  return _wrap(text, size, weight, AskLook.cardWidth(type)! - 32);
}

/// 몇 %인지. 답이 없으면 0이다.
int sharePercent(int count, int total) => total == 0 ? 0 : (count / total * 100).round();

// 서버의 WebLink와 같다. @가 든 주소는 다른 사이트처럼 보일 수 있어 받지 않는다
final _link = RegExp(r'^https://[A-Za-z0-9.-]+\.[A-Za-z]{2,}(:[0-9]+)?([/?#]\S*)?$');

/// 적은 주소에 https를 붙인다. 열 수 없는 주소면 null이다.
String? toLink(String value) {
  final text = value.trim(), url = Uri.tryParse(text.contains('://') ? text : 'https://$text')?.toString();
  return url != null && url.length <= 500 && _link.hasMatch(url) ? url : null;
}

String hostOf(String url) => Uri.tryParse(url)?.authority ?? url;

final _isIos = defaultTargetPlatform == TargetPlatform.iOS;

final _hangul = RegExp('[가-힣ㄱ-ㅎㅏ-ㅣ]');

/// 스티커의 글자. 사진에 합치지 않아 화면의 글꼴로 쓴다.
TextStyle askStyle(double size, FontWeight weight, Color color, {double? height, String text = ''}) => TextStyle(
  fontFamily: _isIos ? 'CupertinoSystemText' : null,
  fontSize: size,
  height: height,
  leadingDistribution: TextLeadingDistribution.even,
  // Flutter는 iPhone 영문 글꼴의 크기에 따른 자간을 넣지 않아 웹보다 넓어진다. 한글 글꼴에는 그런 자간이 없다
  letterSpacing: !_isIos || size < 13 || _hangul.hasMatch(text)
      ? 0
      : size < 17
      ? size * -.01
      : size * -.024,
  // iPhone의 한글은 600이 한 단계 얇은 것으로 나와 웹과 달라진다
  fontWeight: _isIos && weight == FontWeight.w600 && _hangul.hasMatch(text) ? FontWeight.w700 : weight,
  color: color,
);

TextPainter _textOf(String text, double size, FontWeight weight, Color color) => TextPainter(
  text: TextSpan(
    text: text,
    style: askStyle(size, weight, color, text: text),
  ),
  textDirection: TextDirection.ltr,
  maxLines: 1,
)..layout();

List<String> _wrap(String text, double size, FontWeight weight, double width) =>
    wrapWords(text, (line) => _textOf(line, size, weight, _ink).width <= width);

/// [at]의 가운데 높이에 한 줄을 쓴다. [align]이 0이면 거기서 시작하고 .5면 가운데에 온다.
void _line(Canvas canvas, String text, double size, FontWeight weight, Color color, Offset at, {double align = 0}) {
  final line = _textOf(text, size, weight, color);
  line.paint(canvas, at - Offset(line.width * align, line.height / 2));
}

/// [room]에 들어갈 때까지 글자를 줄여 여러 줄로 쓴다.
void _paragraph(
  Canvas canvas,
  String text,
  Rect room,
  (double, double, FontWeight) font,
  Color color, {
  bool isCentered = true,
}) {
  var (size, step, weight) = font;
  var lines = _wrap(text, size, weight, room.width);
  while (lines.length * step > room.height + .5 && size > 7) {
    size *= .94;
    step *= .94;
    lines = _wrap(text, size, weight, room.width);
  }
  for (final (index, line) in lines.indexed) {
    _line(
      canvas,
      line.trimRight(),
      size,
      weight,
      color,
      Offset(isCentered ? room.center.dx : room.left, room.center.dy + (index + .5 - lines.length / 2) * step),
      align: isCentered ? .5 : 0,
    );
  }
}

void _emoji(Canvas canvas, String emoji, double size, Offset at) {
  final text = _textOf(emoji, size, FontWeight.w400, const Color(0xFF000000));
  text.paint(canvas, at - text.size.center(Offset.zero));
}

void _block(Canvas canvas, Color color, Rect rect, double radius) =>
    canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)), Paint()..color = color);

Paint _pen(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = width
  ..color = color;

/// 링크의 고리. 24 칸에 그린다.
final _chain = Path()
  ..moveTo(10, 14)
  ..relativeArcToPoint(const Offset(6.5, .3), radius: const Radius.circular(4.5), clockwise: false)
  ..relativeLineTo(3, -3)
  ..relativeArcToPoint(const Offset(-6.4, -6.4), radius: const Radius.circular(4.5), clockwise: false)
  ..relativeLineTo(-1.2, 1.2)
  ..moveTo(14, 10)
  ..relativeArcToPoint(const Offset(-6.5, -.3), radius: const Radius.circular(4.5), clockwise: false)
  ..relativeLineTo(-3, 3)
  ..relativeArcToPoint(const Offset(6.4, 6.4), radius: const Radius.circular(4.5), clockwise: false)
  ..relativeLineTo(1.2, -1.2);

/// 서버에 보낼 스티커. 자리는 사진에 대한 비율이고 각도는 도다.
StickerDraft stickerDraftOf(StoryItem item) {
  final look = item.look as AskLook, size = look.size * item.at.scale;
  return (
    type: look.type,
    place: (
      x: item.at.center.dx / storySize.width,
      y: item.at.center.dy / storySize.height,
      width: min(1, size.width / storySize.width),
      height: min(1, size.height / storySize.height),
      rotation: (item.at.angle * 180 / pi).remainder(360),
      style: look.style,
    ),
    text: look.text,
    options: look.options,
    emoji: look.emoji.isEmpty ? null : look.emoji,
    url: look.url.isEmpty ? null : look.url,
    memberId: look.memberId,
  );
}
