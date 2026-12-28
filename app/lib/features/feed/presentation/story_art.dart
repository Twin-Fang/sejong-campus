import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/new_id.dart';
import 'photo_tools.dart';
import 'story_ask.dart';
import 'story_filter.dart';
import 'story_ink.dart';

// 웹의 web/lib/story.ts와 값과 그리는 방법이 같다. 고치면 함께 고친다

/// 스토리 사진의 크기. 얹은 것의 자리와 크기는 모두 이 칸으로 센다.
const storySize = Size(1080, 1920);

/// 새로 얹는 자리.
const storyMiddle = Offset(540, 985);

/// 글자가 줄을 바꾸는 폭과 줄 높이.
const _textWidth = 860.0;
const storyLine = 1.25;

/// 글꼴. 이름, 출처, 라이선스는 assets/story/fonts/OFL.txt에 있다. [round]는 배경 상자의 모서리다.
enum StoryFont {
  basic('기본', .24),
  heavy('굵은 고딕', .1),
  serif('명조', 0),
  pen('손글씨', .3),
  round('둥근', .4),
  poster('포스터', .06),
  typewriter('타자기', 0),
  pixel('픽셀', 0),
  brush('붓', .2),
  deco('장식', .3);

  const StoryFont(this.label, this.corner);

  final String label;
  final double corner;

  /// 글꼴에 없는 글자는 기본 글꼴로, 이모지는 기기의 글꼴로 보인다.
  TextStyle style(double size, Color color) => TextStyle(
    fontFamily: 'story-$name',
    fontFamilyFallback: const ['story-basic'],
    fontSize: size,
    height: storyLine,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    wordSpacing: 0,
    fontWeight: FontWeight.w400,
    decoration: TextDecoration.none,
    color: color,
  );

  /// 이모지가 섞여도 줄 높이가 같다.
  StrutStyle strut(double size) => StrutStyle(
    fontFamily: 'story-$name',
    fontFamilyFallback: const ['story-basic'],
    fontSize: size,
    height: storyLine,
    leadingDistribution: TextLeadingDistribution.even,
    forceStrutHeight: true,
  );
}

typedef StoryColor = (Color, String);

const storyColors = <List<StoryColor>>[
  [
    (Color(0xFFFFFFFF), '흰색'),
    (Color(0xFF000000), '검은색'),
    (Color(0xFF029AF7), '파란색'),
    (Color(0xFF50C33B), '초록색'),
    (Color(0xFFFFC840), '노란색'),
    (Color(0xFFFF8503), '주황색'),
    (Color(0xFFFF3350), '빨간색'),
    (Color(0xFFE40068), '진한 분홍색'),
    (Color(0xFFB400C1), '보라색'),
  ],
  [
    (Color(0xFFED0014), '진한 빨간색'),
    (Color(0xFFED858E), '분홍색'),
    (Color(0xFFFFD2D3), '연한 분홍색'),
    (Color(0xFFFFDBB4), '살구색'),
    (Color(0xFFFFC382), '연한 주황색'),
    (Color(0xFFD28F46), '황토색'),
    (Color(0xFF996439), '갈색'),
    (Color(0xFF432324), '진한 갈색'),
    (Color(0xFF1C4928), '진한 초록색'),
  ],
  [
    (Color(0xFF262626), '회색 1'),
    (Color(0xFF363636), '회색 2'),
    (Color(0xFF555555), '회색 3'),
    (Color(0xFF737373), '회색 4'),
    (Color(0xFF999999), '회색 5'),
    (Color(0xFFB2B2B2), '회색 6'),
    (Color(0xFFC7C7C7), '회색 7'),
    (Color(0xFFDBDBDB), '회색 8'),
    (Color(0xFFEFEFEF), '회색 9'),
  ],
];

/// 놓인 자리. [center]는 가운데이고 [angle]은 라디안이다.
class Placed {
  const Placed({this.center = storyMiddle, this.scale = 1, this.angle = 0});

  final Offset center;
  final double scale;
  final double angle;

  Placed copyWith({Offset? center, double? scale, double? angle}) =>
      Placed(center: center ?? this.center, scale: scale ?? this.scale, angle: angle ?? this.angle);
}

/// 사진 위에 얹은 것 하나.
class StoryItem {
  StoryItem(this.look, {this.at = const Placed(), String? id}) : id = id ?? newId();

  final String id;
  final StoryLook look;
  final Placed at;

  StoryItem copyWith({StoryLook? look, Placed? at}) => StoryItem(look ?? this.look, at: at ?? this.at, id: id);
}

/// 얹은 것의 모양. 가운데가 (0, 0)인 자리에 그린다.
abstract class StoryLook {
  const StoryLook();

  /// 화면 낭독기가 읽는 이름.
  String get label;

  /// 키우기 전의 크기.
  Size get size;

  void paint(Canvas canvas);
}

enum StoryBox {
  none('없음'),

  /// 글자색에 맞춘 상자.
  matched('맞춤 배경'),
  filled('글자색 배경');

  const StoryBox(this.label);

  final String label;
}

class TextLook extends StoryLook {
  TextLook({
    this.text = '',
    this.lines = const [],
    this.font = StoryFont.basic,
    this.fontSize = 88,
    this.color = const Color(0xFFFFFFFF),
    this.box = StoryBox.none,
    this.align = TextAlign.center,
  });

  final String text;

  /// 바뀐 줄 그대로다.
  final List<String> lines;
  final StoryFont font;
  final double fontSize;
  final Color color;
  final StoryBox box;
  final TextAlign align;

  TextLook copyWith({String? text, StoryFont? font, double? fontSize, Color? color, StoryBox? box, TextAlign? align}) =>
      TextLook(
        text: text ?? this.text,
        lines: lines,
        font: font ?? this.font,
        fontSize: fontSize ?? this.fontSize,
        color: color ?? this.color,
        box: box ?? this.box,
        align: align ?? this.align,
      );

  /// 줄을 나누고, 높이가 [room]을 넘으면 들어갈 때까지 글자를 줄인다.
  TextLook laid(double room) {
    var fitted = fontSize;
    var broken = breakLines(text, font, fitted);
    while (broken.length * fitted * storyLine > room && fitted >= 24) {
      fitted *= .94;
      broken = breakLines(text, font, fitted);
    }
    return TextLook(text: text, lines: broken, font: font, fontSize: fitted, color: color, box: box, align: align);
  }

  @override
  String get label => '글자 $text';

  late final _painters = [for (final line in lines) _textOf(line.trimRight(), font, fontSize, _ink)];

  Color get _ink => box == StoryBox.filled ? contrastOf(color) : color;

  /// 가장 긴 줄의 너비.
  late final double width = _painters.fold(fontSize * .3, (widest, line) => max(widest, line.width));

  @override
  Size get size =>
      Size(width + fontSize * .6, lines.length * fontSize * storyLine + (box == StoryBox.none ? 0 : fontSize * .2));

  @override
  void paint(Canvas canvas) {
    final height = fontSize * storyLine, top = -lines.length * height / 2;
    double left(double line) => switch (align) {
      TextAlign.left => -width / 2,
      TextAlign.right => width / 2 - line,
      _ => -line / 2,
    };
    if (box != StoryBox.none) _paintBox(canvas, top, height, left);
    for (final (index, line) in _painters.indexed) {
      line.paint(canvas, Offset(left(line.width), top + index * height));
    }
  }

  /// 줄마다 상자를 놓고 이웃한 줄을 잇는다. 둥근 선으로 두르면 바깥 모서리가 둥글어진다.
  void _paintBox(Canvas canvas, double top, double height, double Function(double line) left) {
    final pad = fontSize * .3, round = fontSize * font.corner, grow = fontSize * .1;
    (double, double)? span(int index) {
      if (index < 0 || index >= lines.length || lines[index].trim().isEmpty) return null;
      final from = left(_painters[index].width);
      return (from - pad + round, from + _painters[index].width + pad - round);
    }

    final path = Path();
    for (var index = 0; index < lines.length; index++) {
      final now = span(index);
      if (now == null) continue;
      final y = top + index * height, next = span(index + 1);
      final from = span(index - 1) == null ? y - grow : y, to = next == null ? y + height + grow : y + height;
      path.addRect(Rect.fromLTRB(now.$1, from + round, now.$2, to - round));
      if (next != null) {
        path.addRect(
          Rect.fromLTWH(max(now.$1, next.$1), y + height / 2, min(now.$2, next.$2) - max(now.$1, next.$1), height),
        );
      }
    }
    final paint = Paint()..color = box == StoryBox.matched ? contrastOf(color) : color;
    canvas.drawPath(path, paint);
    if (round == 0) return;
    canvas.drawPath(
      path,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = round * 2
        ..strokeJoin = StrokeJoin.round,
    );
  }
}

List<String> breakLines(String text, StoryFont font, double size) => [
  for (final paragraph in text.split('\n'))
    ...wrapWords(paragraph, (line) => _textOf(line, font, size, const Color(0xFF000000)).width <= _textWidth),
];

/// 띄어쓰기에서 줄을 바꾸고, 한 줄보다 긴 낱말만 글자에서 바꾼다. 줄 끝의 빈칸은 그 줄에 남긴다.
/// [fits]는 줄 끝의 빈칸을 뺀 글이 한 줄에 들어가는지다.
List<String> wrapWords(String text, bool Function(String line) fits) {
  final lines = <String>[];
  var line = '';
  for (final word in RegExp(r'\S+ *| +').allMatches(text).map((match) => match[0]!)) {
    if (fits((line + word).trimRight())) {
      line += word;
      continue;
    }
    if (line.isNotEmpty) lines.add(line);
    line = '';
    if (fits(word.trimRight())) {
      line = word;
      continue;
    }
    for (final letter in word.characters) {
      if (line.isNotEmpty && !fits((line + letter).trimRight())) {
        lines.add(line);
        line = '';
      }
      line += letter;
    }
  }
  return [...lines, line];
}

TextPainter _textOf(String text, StoryFont font, double size, Color color) => TextPainter(
  text: TextSpan(text: text, style: font.style(size, color)),
  strutStyle: font.strut(size),
  textDirection: TextDirection.ltr,
  maxLines: 1,
)..layout();

/// 이 색 위에서 잘 보이는 색.
Color contrastOf(Color color) =>
    color.r * .299 + color.g * .587 + color.b * .114 > 150 / 255 ? const Color(0xFF000000) : const Color(0xFFFFFFFF);

/// 꾸민 것 모두. [photo]는 처음 자리에서 옮기고 키운 만큼이다.
class StoryArt {
  const StoryArt({
    this.items = const [],
    this.strokes = const [],
    this.filter = StoryFilter.none,
    this.background,
    this.photo = photoHome,
  });

  /// 뒤에 있을수록 위에 놓인다.
  final List<StoryItem> items;

  /// 그린 획. 얹은 것보다 아래에 놓인다.
  final List<Stroke> strokes;
  final StoryFilter filter;

  /// 고르지 않았으면 null이고 사진의 평균 색이다.
  final Color? background;
  final Placed photo;

  static const photoHome = Placed(center: Offset(540, 960));

  bool get isBlank =>
      items.isEmpty && strokes.isEmpty && filter == StoryFilter.none && background == null && photo == photoHome;

  StoryArt copyWith({
    List<StoryItem>? items,
    List<Stroke>? strokes,
    StoryFilter? filter,
    Color? background,
    Placed? photo,
  }) => StoryArt(
    items: items ?? this.items,
    strokes: strokes ?? this.strokes,
    filter: filter ?? this.filter,
    background: background ?? this.background,
    photo: photo ?? this.photo,
  );

  /// 사진의 자리와 배경색만 처음으로 돌린다.
  StoryArt resetPhoto() => StoryArt(items: items, strokes: strokes, filter: filter);

  /// 그리는 차례. 답하는 스티커는 사진에 합치지 않고 그 위에 그리므로 늘 맨 위에 있다.
  List<StoryItem> get layered => [...items.where((item) => item.look is! AskLook), ...asks];

  Iterable<StoryItem> get asks => items.where((item) => item.look is AskLook);

  /// 사진 한 장으로 합쳐 올릴 것만 남긴다.
  StoryArt get flat => copyWith(items: items.where((item) => item.look is! AskLook).toList());

  StoryItem? find(String id) => items.where((item) => item.id == id).firstOrNull;

  /// 있으면 그 자리에서 바꾸고 없으면 맨 위에 얹는다.
  StoryArt put(StoryItem item) => copyWith(
    items: find(item.id) == null ? [...items, item] : [for (final one in items) one.id == item.id ? item : one],
  );

  StoryArt remove(String id) => copyWith(items: items.where((item) => item.id != id).toList());

  StoryArt lift(String id) =>
      copyWith(items: [...items.where((item) => item.id != id), ...items.where((item) => item.id == id)]);
}

/// 이보다 넓은 사진은 채우면 많이 잘려서 통째로 보인다.
const _widest = .85;

/// 꾸밀 사진.
class StoryPhoto {
  const StoryPhoto(this.image, this.average);

  static Future<StoryPhoto> load(PhotoDraft photo) async {
    final image = await decodePhoto(photo.bytes, 2560);
    final small = await decodePhoto(photo.bytes, 24);
    final pixels = (await small.toByteData())!.buffer.asUint8List();
    small.dispose();
    final sum = [0, 0, 0];
    for (var index = 0; index < pixels.length; index++) {
      if (index % 4 < 3) sum[index % 4] += pixels[index];
    }
    final count = pixels.length ~/ 4;
    return StoryPhoto(image, Color.fromARGB(255, sum[0] ~/ count, sum[1] ~/ count, sum[2] ~/ count));
  }

  final ui.Image image;

  /// 평균 색. 사진이 덮지 않은 자리에 칠한다.
  final Color average;

  bool get isWide => image.width / image.height > _widest;
}

/// 화면과 올릴 사진을 똑같이 그린다. 캔버스의 한 칸이 스토리 사진의 한 칸이다.
/// [live]는 그리는 중인 획이다.
/// [draft]는 지금 고치는 것이다. 나머지를 어둡게 하고 맨 위에 그린다.
void paintStory(Canvas canvas, StoryPhoto photo, StoryArt art, {StoryItem? draft, Stroke? live}) {
  const all = Rect.fromLTWH(0, 0, 1080, 1920);
  canvas
    ..clipRect(all)
    ..drawColor(art.background ?? art.filter.tint(photo.average), BlendMode.src);
  _place(canvas, art.photo, () {
    final image = photo.image, from = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(photo.isWide ? BoxFit.contain : BoxFit.cover, from, storySize);
    final scale = fitted.destination.width / fitted.source.width;
    canvas.drawImageRect(
      image,
      Offset.zero & from,
      Rect.fromCenter(center: Offset.zero, width: from.width * scale, height: from.height * scale),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = art.filter.color,
    );
  });
  paintInk(canvas, art.strokes, live);
  for (final item in art.layered) {
    if (item.id != draft?.id) _place(canvas, item.at, () => item.look.paint(canvas));
  }
  if (draft == null) return;
  canvas.drawRect(all, Paint()..color = const Color(0x99000000));
  _place(canvas, draft.at, () => draft.look.paint(canvas));
}

void _place(Canvas canvas, Placed at, VoidCallback paint) {
  canvas
    ..save()
    ..translate(at.center.dx, at.center.dy)
    ..rotate(at.angle)
    ..scale(at.scale);
  paint();
  canvas.restore();
}

/// 꾸민 것을 그림 한 장으로 합친다.
Future<ui.Image> composeStory(StoryPhoto photo, StoryArt art, {double scale = 1}) async {
  final recorder = ui.PictureRecorder();
  paintStory(Canvas(recorder)..scale(scale), photo, art);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage((storySize.width * scale).round(), (storySize.height * scale).round());
  } finally {
    picture.dispose();
  }
}

/// 올릴 사진. 새로 그려서 위치 정보가 남지 않는다.
Future<PhotoDraft> renderStory(StoryPhoto photo, StoryArt art) async {
  final image = await composeStory(photo, art);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return PhotoDraft(bytes: png!.buffer.asUint8List(), aspect: storySize.aspectRatio);
}

class StoryPainter extends CustomPainter {
  const StoryPainter(this.photo, this.art, {this.draft, this.live});

  final StoryPhoto photo;
  final StoryArt art;
  final StoryItem? draft;
  final Stroke? live;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / storySize.width);
    paintStory(canvas, photo, art, draft: draft, live: live);
  }

  @override
  bool shouldRepaint(StoryPainter old) =>
      old.photo != photo || old.art != art || old.draft != draft || old.live != live;
}

/// 답하는 스티커만 그린다. 보는 화면처럼 사진을 어둡게 한 막보다 위에 놓을 때 쓴다.
class AsksPainter extends CustomPainter {
  const AsksPainter(this.art);

  final StoryArt art;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20)))
      ..scale(size.width / storySize.width);
    for (final item in art.asks) {
      _place(canvas, item.at, () => item.look.paint(canvas));
    }
  }

  @override
  bool shouldRepaint(AsksPainter old) => old.art != art;
}
