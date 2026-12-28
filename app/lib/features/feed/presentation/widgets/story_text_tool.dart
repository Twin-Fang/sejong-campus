import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/line_icon.dart';
import '../feed_tone.dart';
import '../story_art.dart';
import 'story_tool_parts.dart';

const _maxLength = 200;
const _minSize = 46.0, _maxSize = 240.0;

/// 글자를 쓰는 자리의 위에 남기는 높이와, 도구 막대의 아래에서 쓰는 자리까지의 높이.
const _above = 78.0, _below = 94.5;

/// 자판이 없을 때 도구 막대가 사진 판 아래로 나온 높이와, 자판과 떨어진 거리.
const _barOut = 34.5, _barGap = 8.0;

/// 커서가 줄 끝에서 넘어가지 않게 두는 폭과, Flutter가 커서 몫으로 빼 두는 폭.
const _slack = 12.0, _caret = 3.0;

/// 화면에서 줄이 바뀐 자리를 그대로 보인다. 글자 수가 같아 커서의 자리가 바뀌지 않는다.
class StoryTextController extends TextEditingController {
  StoryTextController({super.text});

  List<String> lines = const [];

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final letters = StringBuffer();
    var at = 0;
    for (final line in lines) {
      final end = at + line.length;
      if (end > text.length) break;
      letters.write(text.substring(at, end));
      at = end;
      if (at == text.length) break;
      if (text[at] == '\n') {
        letters.write('\n');
        at++;
      } else if (line.endsWith(' ')) {
        final whole = letters.toString();
        letters
          ..clear()
          ..write(whole.substring(0, whole.length - 1))
          ..write('\n');
      }
    }
    letters.write(text.substring(at));
    return TextSpan(text: letters.toString(), style: style);
  }
}

/// 글자 쓰기. 보이는 글자는 사진 위에 그린 것이고, 입력 칸은 같은 자리에 글자 없이 커서만 보인다.
class StoryTextTool extends StatefulWidget {
  const StoryTextTool({
    super.key,
    required this.item,
    required this.controller,
    required this.width,
    required this.onChanged,
    required this.onDropper,
    required this.onDone,
    required this.bar,
    this.startsWithColors = false,
  });

  final StoryItem item;
  final StoryTextController controller;

  /// 사진 판의 너비.
  final double width;
  final ValueChanged<TextLook> onChanged;
  final VoidCallback onDropper;
  final VoidCallback onDone;

  /// 도구 막대의 아래가 놓이는 높이.
  final double bar;

  /// 색 고르기를 먼저 보인다. 사진에서 색을 고르고 돌아왔을 때다.
  final bool startsWithColors;

  /// 도구 막대가 놓일 높이. [visible]은 자판 위로 보이는 높이다.
  static double barOf(double board, double visible, {required bool hasKeyboard}) =>
      hasKeyboard ? (visible - _barGap).clamp(0, board + _barOut) : board + _barOut;

  /// 쓰는 자리의 가운데에 놓고 줄을 나눈다. [scale]은 스토리 사진의 한 칸이 화면에서 차지하는 크기다.
  static StoryItem lay(StoryItem item, double bar, double scale) {
    final room = (bar - _below - _above).clamp(120.0, double.infinity);
    return item.copyWith(
      look: (item.look as TextLook).laid(room / scale),
      at: Placed(center: Offset(storySize.width / 2, (_above + room / 2) / scale)),
    );
  }

  @override
  State<StoryTextTool> createState() => _StoryTextToolState();
}

class _StoryTextToolState extends State<StoryTextTool> {
  late bool _hasColors = widget.startsWithColors;

  TextLook get _look => widget.item.look as TextLook;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      _field(),
      Positioned(
        left: 0,
        // 자판이 있으면 위로 올리고 줄인다
        top: widget.bar < widget.width * 16 / 9 ? 64 : 209.5,
        child: StorySlider(
          label: '글자 크기',
          min: _minSize,
          max: _maxSize,
          value: _look.fontSize,
          height: widget.bar < widget.width * 16 / 9 ? 200 : 264,
          onChanged: (size) => widget.onChanged(_look.copyWith(fontSize: size)),
        ),
      ),
      Positioned(top: 0, right: 0, child: StoryAct('완료', isMain: true, onTap: widget.onDone)),
      Positioned(left: 0, right: 0, top: widget.bar - 107.5, height: 107.5, child: _bars()),
    ],
  );

  Widget _field() {
    final look = _look, scale = widget.width / storySize.width;
    final text = look.width * scale, width = text + _slack * 2 + _caret;
    final height = look.lines.length * look.fontSize * storyLine * scale;
    final center = widget.item.at.center * scale;
    widget.controller.lines = look.lines;
    return Positioned(
      left: switch (look.align) {
        TextAlign.left => center.dx - text / 2,
        TextAlign.right => center.dx + text / 2 - width + _caret,
        _ => center.dx - (width - _caret) / 2,
      },
      top: center.dy - height / 2,
      width: width,
      height: height,
      child: MediaQuery.withNoTextScaling(
        child: Semantics(
          label: '사진에 얹을 글자',
          child: TextField(
            controller: widget.controller,
            autofocus: true,
            maxLines: null,
            inputFormatters: [LengthLimitingTextInputFormatter(_maxLength)],
            onChanged: (text) => widget.onChanged(look.copyWith(text: text)),
            textAlign: look.align,
            style: look.font.style(look.fontSize * scale, Colors.transparent),
            strutStyle: look.font.strut(look.fontSize * scale),
            scrollPhysics: const NeverScrollableScrollPhysics(),
            cursorColor: const Color(0xFF6D80FF),
            autocorrect: false,
            keyboardAppearance: Brightness.dark,
            decoration: null,
          ),
        ),
      ),
    );
  }

  Widget _bars() => Column(
    children: [
      if (_hasColors)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.5),
          child: StoryPalette(
            value: _look.color,
            onPicked: (color) => widget.onChanged(_look.copyWith(color: color)),
            onDropper: widget.onDropper,
          ),
        )
      else
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: SizedBox(
            height: 38,
            child: StoryCarousel(
              gap: 8,
              value: _look.font,
              onChanged: (font) => widget.onChanged(_look.copyWith(font: font)),
              options: [
                for (final font in StoryFont.values) (value: font, label: font.label, builder: _fontChip(font)),
              ],
            ),
          ),
        ),
      const SizedBox(height: 11.5),
      Container(
        height: 44,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(color: const Color(0xFF1F1F1F), borderRadius: BorderRadius.circular(10)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _tool('글꼴', isPicked: !_hasColors, onTap: () => setState(() => _hasColors = false), child: _aa),
            _tool('글자색', isPicked: _hasColors, onTap: () => setState(() => _hasColors = true), child: _wheel),
            _tool(
              '정렬, 지금은 ${switch (_look.align) {
                TextAlign.left => '왼쪽',
                TextAlign.right => '오른쪽',
                _ => '가운데',
              }}',
              onTap: () => widget.onChanged(
                _look.copyWith(
                  align: switch (_look.align) {
                    TextAlign.center => TextAlign.left,
                    TextAlign.left => TextAlign.right,
                    _ => TextAlign.center,
                  },
                ),
              ),
              child: LineIcon(
                switch (_look.align) {
                  TextAlign.left => FeedGlyph.alignLeft,
                  TextAlign.right => FeedGlyph.alignRight,
                  _ => FeedGlyph.alignCenter,
                },
                size: 22,
                color: AppColors.onSolid,
              ),
            ),
            _tool(
              '글자 배경, 지금은 ${_look.box.label}',
              onTap: () => widget.onChanged(
                _look.copyWith(box: StoryBox.values[(_look.box.index + 1) % StoryBox.values.length]),
              ),
              child: _boxed,
            ),
          ],
        ),
      ),
    ],
  );

  Widget Function(bool isPicked) _fontChip(StoryFont font) =>
      (isPicked) => Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isPicked ? AppColors.onSolid : null,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.onSolid.withValues(alpha: .16)),
        ),
        child: Text(
          font.label,
          textScaler: TextScaler.noScaling,
          style: font.style(16, isPicked ? Colors.black : AppColors.onSolid),
        ),
      );

  Widget _tool(String label, {required VoidCallback onTap, required Widget child, bool isPicked = false}) => Semantics(
    button: true,
    selected: isPicked,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.select();
        onTap();
      },
      child: Center(
        child: Container(
          width: 47,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isPicked ? AppColors.onSolid.withValues(alpha: .3) : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: child,
        ),
      ),
    ),
  );

  static const _aa = Text(
    'Aa',
    textScaler: TextScaler.noScaling,
    style: TextStyle(fontSize: 20, height: 1.2, fontWeight: FontWeight.w500, color: AppColors.onSolid),
  );

  static final _wheel = Container(
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.onSolid, width: 2),
      gradient: const SweepGradient(
        transform: GradientRotation(-1.5708),
        colors: [
          Color(0xFFFF3B30),
          Color(0xFFFF9500),
          Color(0xFFFFE500),
          Color(0xFF34C759),
          Color(0xFF00C7FF),
          Color(0xFF0066FF),
          Color(0xFFAF52DE),
          Color(0xFFFF2D8E),
          Color(0xFFFF3B30),
        ],
      ),
    ),
  );

  Widget get _boxed => Container(
    width: 22,
    height: 22,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: switch (_look.box) {
        StoryBox.none => null,
        StoryBox.matched => Colors.black,
        StoryBox.filled => AppColors.onSolid,
      },
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: AppColors.onSolid, width: _look.box == StoryBox.matched ? 1 : 2),
    ),
    child: Text(
      'A',
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: 13,
        height: 1,
        fontWeight: FontWeight.w700,
        color: _look.box == StoryBox.filled ? Colors.black : AppColors.onSolid,
      ),
    ),
  );
}
