import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../auth/domain/entities/avatar.dart';
import 'story_art.dart';

const _ink = Color(0xFF0C1014);
const _white = Color(0xFFFFFFFF);

/// 눌러서 모양을 바꾸는 것.
abstract class StyledLook extends StoryLook {
  const StyledLook(this.style);

  static const styles = 3;

  final int style;

  /// 다음 모양.
  StyledLook get next;
}

class EmojiLook extends StoryLook {
  EmojiLook(this.value);

  final String value;
  late final _painter = TextPainter(
    text: TextSpan(
      text: value,
      style: const TextStyle(fontSize: 218, color: Color(0xFF000000)),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  String get label => '이모지 $value';

  @override
  Size get size => const Size.square(260);

  @override
  void paint(Canvas canvas) => _painter.paint(canvas, -_painter.size.center(Offset.zero));
}

class CharacterLook extends StoryLook {
  const CharacterLook(this.avatar, this.image);

  final Avatar avatar;
  final ui.Image image;

  static String asset(Avatar avatar) => 'assets/story/characters/${avatar.code}.webp';

  @override
  String get label => '캐릭터 ${avatar.label}';

  @override
  Size get size => const Size.square(420);

  @override
  void paint(Canvas canvas) => _cover(canvas, image, Offset.zero & size, shift: size);
}

class PhotoLook extends StyledLook {
  const PhotoLook(this.image, [super.style = 0]);

  static const _long = 560.0;

  final ui.Image image;

  @override
  PhotoLook get next => PhotoLook(image, (style + 1) % StyledLook.styles);

  @override
  String get label => '사진';

  @override
  Size get size => style == 1
      ? const Size.square(_long * .8)
      : Size(image.width.toDouble(), image.height.toDouble()) * (_long / max(image.width, image.height));

  @override
  void paint(Canvas canvas) {
    final to = Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height);
    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(
          to,
          Radius.circular(switch (style) {
            0 => 36,
            1 => to.width / 2,
            _ => 0,
          }),
        ),
      );
    _cover(canvas, image, Offset.zero & size, shift: size);
    canvas.restore();
  }
}

/// 흰 즉석 사진 틀. 아래에 글과 찍은 때가 있다.
class FrameLook extends StoryLook {
  const FrameLook(this.image, this.taken, {this.caption = ''});

  final ui.Image image;
  final DateTime taken;
  final String caption;

  static const _edge = 44.0, _photo = 665.0;

  /// 글을 쓰는 자리와 글자 크기. 틀의 왼쪽 위에서 잰다.
  static const captionSpot = Rect.fromLTWH(_edge, 748, 695 - _edge * 2, 55);
  static const captionSize = 44.0;
  static const captionLength = 13;

  FrameLook write(String caption) => FrameLook(image, taken, caption: caption);

  @override
  String get label => '프레임 $caption'.trim();

  @override
  Size get size => const Size(695, 923);

  @override
  void paint(Canvas canvas) {
    final box = Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height);
    canvas.drawRect(box, Paint()..color = _white);
    _cover(canvas, image, Rect.fromLTWH(_edge, _edge, size.width - _edge * 2, _photo), shift: size);
    _line(canvas, caption, captionSize, _ink, box.topLeft + captionSpot.topLeft, captionSpot.height, align: 0);
    final when = '${taken.month}월 ${taken.day}일 · ${_half(taken)} ${_clock(taken)}';
    _line(canvas, when, 33, const Color(0xFF6A717A), box.topLeft + const Offset(_edge, 838), 44, align: 0);
  }
}

/// 시각: 글자만, 숫자판, 바늘 시계.
class TimeLook extends StyledLook {
  TimeLook(this.at, [super.style = 0]);

  final DateTime at;

  static const _tile = Color(0xCC262626);

  late final Size _size = switch (style) {
    0 => Size(_widthOf(_clock(at), 200) + 20, 220),
    1 => Size(_clock(at).length > 4 ? 600 : 472, 190),
    _ => const Size.square(360),
  };

  @override
  TimeLook get next => TimeLook(at, (style + 1) % StyledLook.styles);

  @override
  String get label => '시각 ${_half(at)} ${_clock(at)}';

  @override
  Size get size => _size;

  @override
  void paint(Canvas canvas) {
    if (style == 0) return _line(canvas, _clock(at), 200, _white, const Offset(0, -110), 220);
    if (style == 2) return _paintHands(canvas);
    var x = -size.width / 2;
    void tile(double width) => canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, -95, width, 190), const Radius.circular(20)),
      Paint()..color = _tile,
    );
    tile(88);
    _line(canvas, _half(at), 34, _white, Offset(x + 44, 40), 40);
    x += 96;
    for (final digit in _clock(at).replaceAll(':', '').split('')) {
      tile(120);
      _line(canvas, digit, 140, _white, Offset(x + 60, -95), 190);
      x += 128;
    }
  }

  void _paintHands(Canvas canvas) {
    canvas.drawCircle(Offset.zero, 180, Paint()..color = _white);
    void hand(double turn, double from, double to, double width, Color color) {
      final way = Offset(sin(turn * 2 * pi), -cos(turn * 2 * pi));
      canvas.drawLine(
        way * from,
        way * to,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    for (var hour = 0; hour < 12; hour++) {
      final isQuarter = hour % 3 == 0;
      hand(hour / 12, isQuarter ? 142 : 154, 160, isQuarter ? 8 : 4, _ink);
    }
    hand(at.hour % 12 / 12 + at.minute / 720, 0, 86, 16, _ink);
    hand(at.minute / 60, 0, 126, 10, const Color(0xFFC3002F));
  }
}

/// 날짜: 흰 알약, 달력 한 장, 글자만.
class DateLook extends StyledLook {
  DateLook(this.at, [super.style = 0]);

  final DateTime at;

  String get _text => '${at.month}월 ${at.day}일 $_weekday';

  String get _weekday => '${'월화수목금토일'[at.weekday - 1]}요일';

  late final Size _size = switch (style) {
    0 => Size(_widthOf(_text, 64) + 88, 124),
    1 => const Size(330, 360),
    _ => Size(_widthOf(_text, 64) + 20, 90),
  };

  @override
  DateLook get next => DateLook(at, (style + 1) % StyledLook.styles);

  @override
  String get label => '날짜 $_text';

  @override
  Size get size => _size;

  @override
  void paint(Canvas canvas) {
    final box = Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height);
    if (style == 1) {
      const corner = Radius.circular(36);
      canvas
        ..drawRRect(RRect.fromRectAndRadius(box, corner), Paint()..color = _white)
        ..drawRRect(
          RRect.fromRectAndCorners(box.topLeft & const Size(330, 96), topLeft: corner, topRight: corner),
          Paint()..color = const Color(0xFFC3002F),
        );
      _line(canvas, '${at.month}월', 52, _white, const Offset(0, -180), 96);
      _line(canvas, '${at.day}', 160, _ink, const Offset(0, -78), 180);
      return _line(canvas, _weekday, 40, _ink, const Offset(0, 100), 56);
    }
    if (style == 0) {
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(30)), Paint()..color = _white);
    }
    _line(canvas, _text, 64, style == 0 ? _ink : _white, const Offset(0, -62), 124);
  }
}

String _clock(DateTime at) => '${at.hour % 12 == 0 ? 12 : at.hour % 12}:${'${at.minute}'.padLeft(2, '0')}';

String _half(DateTime at) => at.hour < 12 ? '오전' : '오후';

TextPainter _text(String text, double size, Color color) => TextPainter(
  text: TextSpan(text: text, style: StoryFont.basic.style(size, color)),
  strutStyle: StoryFont.basic.strut(size),
  textDirection: TextDirection.ltr,
  maxLines: 1,
)..layout();

double _widthOf(String text, double size) => _text(text, size, _ink).width;

/// 한 줄을 쓴다. [top]은 줄의 위이고, [align]이 0이면 거기서 시작하고 .5면 가운데에 온다.
void _line(Canvas canvas, String text, double size, Color color, Offset top, double height, {double align = .5}) {
  final line = _text(text, size, color);
  line.paint(canvas, top + Offset(-line.width * align, (height - line.height) / 2));
}

/// [to]를 채우게 그린다. [to]는 [shift] 크기의 왼쪽 위에서 잰 자리다.
void _cover(Canvas canvas, ui.Image image, Rect to, {required Size shift}) {
  final from = Size(image.width.toDouble(), image.height.toDouble());
  final fitted = applyBoxFit(BoxFit.cover, from, to.size);
  canvas.drawImageRect(
    image,
    Alignment.center.inscribe(fitted.source, Offset.zero & from),
    to.shift(-shift.center(Offset.zero)),
    Paint()..filterQuality = FilterQuality.medium,
  );
}
