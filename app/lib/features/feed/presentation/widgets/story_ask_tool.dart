import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/story_sticker.dart';
import '../feed_tone.dart';
import '../story_ask.dart';
import 'story_sticker_sheet.dart';
import 'story_text_tool.dart';
import 'story_tool_parts.dart';

// 서버 StoryStickerRequest의 @Size와 맞춘다
const _maxTitle = 100, _maxOption = 30;

const pollDefaults = ['예', '아니요'];
const _maxOptions = 4;

const _sliderEmojis = [
  ['😍', '😂', '😀', '🔥', '😡', '😱', '😢', '🙌'],
  ['❤️', '👏', '🎉', '💯', '🥹', '🤔', '😴', '📚'],
];
const _reactionEmojis = ['😍', '😂', '😮', '😢'];

/// 새 스티커를 만들고 처음 놓는 자리. 사진 위에서 스티커 위까지의 pt다.
double askTop(StickerType type) => switch (type) {
  StickerType.mention || StickerType.link => 231.5,
  StickerType.poll => 135.5,
  StickerType.question => 267,
  StickerType.slider => 324.5,
  StickerType.reaction => 314.5,
};

/// 설문, 질문, 이모지 막대, 공감을 만들고 고친다. 카드의 치수는 [AskLook]이 그리는 것과 같다.
class StoryAskTool extends StatefulWidget {
  const StoryAskTool({
    super.key,
    required this.look,
    required this.width,
    required this.visible,
    required this.hasKeyboard,
    required this.onChanged,
    required this.onDone,
  });

  final AskLook look;

  /// 사진 판의 너비.
  final double width;

  /// 사진 판의 위에서 자판까지의 높이.
  final double visible;
  final bool hasKeyboard;
  final ValueChanged<AskLook> onChanged;
  final VoidCallback onDone;

  @override
  State<StoryAskTool> createState() => _StoryAskToolState();
}

class _StoryAskToolState extends State<StoryAskTool> {
  late final _title = StoryTextController(text: widget.look.text);
  late final _options = [
    for (var index = 0; index < _maxOptions; index++)
      TextEditingController(text: widget.look.options.elementAtOrNull(index)),
  ];
  int _page = 0;

  AskLook get _look => widget.look;

  StickerType get _type => _look.type;

  bool get _hasEmojis => _type == StickerType.slider || _type == StickerType.reaction;

  /// 보이는 보기의 수. 앞의 것을 채우면 다음 칸이 나온다.
  int get _shown => _options[2].text.trim().isEmpty && _options[3].text.trim().isEmpty ? 3 : _maxOptions;

  @override
  void dispose() {
    _title.dispose();
    for (final option in _options) {
      option.dispose();
    }
    super.dispose();
  }

  double get _height {
    final title = askLines(_type, _look.text).length * askTitle(_type).$2;
    return switch (_type) {
      StickerType.poll => 31 + title + pollOptionsHeight(_shown),
      StickerType.question => questionFace + questionTitle + title + 79,
      StickerType.slider => 17 + title + sliderBelow,
      _ => 112,
    };
  }

  @override
  Widget build(BuildContext context) {
    final px = widget.width / 393, board = widget.width * 16 / 9;
    final top = askTop(_type) * px, room = widget.visible - (_hasEmojis ? 56 : 8);
    // 자판에 가리면 가린 만큼 올린다
    final lift = widget.hasKeyboard ? (top + _height * px - room).clamp(.0, top - 48) : .0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: board,
          child: GestureDetector(excludeFromSemantics: true, onTap: widget.onDone, child: const StoryVeil()),
        ),
        Positioned(
          top: top - lift,
          left: 0,
          right: 0,
          child: Center(
            child: Transform.scale(
              scale: px,
              alignment: Alignment.topCenter,
              child: MediaQuery.withNoTextScaling(
                child: Semantics(container: true, label: '${_type.label} 스티커', child: _card()),
              ),
            ),
          ),
        ),
        if (_type == StickerType.reaction) ...[
          Positioned(top: 166 * px, left: 0, right: 0, child: const StoryHint('공감 스티커')),
          Positioned(top: 281 * px, left: 0, right: 0, child: const StoryHint('누르면 모양이 바뀌어요')),
        ] else
          Positioned(
            top: 4,
            left: 0,
            right: 0,
            child: Center(child: StoryRestyle(_look, onChanged: widget.onChanged)),
          ),
        StoryAct('완료', isMain: true, onTap: widget.onDone),
        if (_type == StickerType.question)
          Positioned(
            left: 0,
            right: 0,
            top: (widget.hasKeyboard ? widget.visible - 12 : board - 16) - 18,
            child: const StoryHint('답은 스토리를 올린 사람만 볼 수 있어요'),
          ),
        if (_hasEmojis)
          Positioned(
            left: 0,
            right: 0,
            top: widget.hasKeyboard
                ? widget.visible - 48
                : _type == StickerType.slider
                ? board - 3.5
                : board + 8,
            child: _emojis(),
          ),
      ],
    );
  }

  Widget _card() => switch (_type) {
    StickerType.poll => _poll(),
    StickerType.question => _question(),
    StickerType.slider => _slider(),
    _ => _reaction(),
  };

  Widget _poll() {
    final color = askCard(_type, _look.style);
    return Container(
      width: 240,
      padding: const EdgeInsets.only(bottom: pollGap),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: color.body, borderRadius: BorderRadius.circular(22)),
      child: Column(
        children: [
          Container(
            color: color.head,
            padding: const EdgeInsets.symmetric(vertical: 15.5),
            child: _titleField(color.headText),
          ),
          for (var index = 0; index < _shown; index++) _optionField(index, color),
        ],
      ),
    );
  }

  Widget _optionField(int index, AskCard color) {
    final isNew = index > 1 && _options[index].text.trim().isEmpty;
    return Container(
      width: 224,
      height: pollHeight,
      margin: const EdgeInsets.only(top: pollGap),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isNew ? null : color.field,
        borderRadius: BorderRadius.circular(24),
        border: isNew ? Border.all(color: color.field, width: 1.5) : null,
      ),
      child: Semantics(
        label: isNew ? '보기 더하기' : '보기 ${index + 1}',
        child: TextField(
          controller: _options[index],
          inputFormatters: [LengthLimitingTextInputFormatter(_maxOption)],
          textInputAction: TextInputAction.done,
          onChanged: (_) => widget.onChanged(_look.copyWith(options: [for (final option in _options) option.text])),
          onSubmitted: (_) => widget.onDone(),
          autocorrect: false,
          keyboardAppearance: Brightness.dark,
          cursorColor: color.text,
          style: askStyle(14, FontWeight.w600, color.text, height: 17.5 / 14, text: _options[index].text),
          decoration: InputDecoration.collapsed(
            hintText: index < pollDefaults.length ? pollDefaults[index] : '보기 더하기...',
            hintStyle: askStyle(14, FontWeight.w400, color.hint, height: 17.5 / 14, text: '가'),
          ),
        ),
      ),
    );
  }

  Widget _question() {
    final color = askCard(_type, _look.style), face = _look.face;
    return SizedBox(
      width: 280,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: const EdgeInsets.only(top: questionFace),
            padding: const EdgeInsets.only(top: questionTitle, bottom: questionBottom),
            decoration: BoxDecoration(color: color.body, borderRadius: BorderRadius.circular(10)),
            child: Column(
              children: [
                _titleField(color.text),
                Container(
                  height: questionField,
                  margin: const EdgeInsets.fromLTRB(questionEdge, 15, questionEdge, 0),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: color.field, borderRadius: BorderRadius.circular(8)),
                  child: Text('답을 적어 주세요', style: askStyle(14, FontWeight.w400, color.hint)),
                ),
              ],
            ),
          ),
          Container(
            width: questionFace * 2,
            height: questionFace * 2,
            alignment: Alignment.center,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.onSolid),
            child: face?.image == null
                ? Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: FeedTone.fill),
                    child: Text(face?.letter ?? '', style: askStyle(18, FontWeight.w600, FeedTone.ink)),
                  )
                : RawImage(image: face!.image, width: 28, height: 28, filterQuality: FilterQuality.medium),
          ),
        ],
      ),
    );
  }

  Widget _slider() {
    final color = askCard(_type, _look.style);
    return Container(
      width: 238,
      padding: const EdgeInsets.only(top: 17),
      decoration: BoxDecoration(color: color.body, borderRadius: BorderRadius.circular(18)),
      child: Column(
        children: [
          _titleField(color.text),
          SizedBox(
            height: sliderBelow,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: sliderFrom,
                  top: sliderBelow - sliderMiddle - 4.5,
                  child: Container(
                    width: sliderTo - sliderFrom,
                    height: 9,
                    decoration: BoxDecoration(color: color.field, borderRadius: BorderRadius.circular(4.5)),
                  ),
                ),
                Positioned(
                  left: sliderFrom - 40,
                  top: sliderBelow - sliderMiddle - 40,
                  width: 80,
                  height: 80,
                  child: ExcludeSemantics(
                    child: Center(
                      child: Text(_look.emoji, style: askStyle(sliderEmoji, FontWeight.w400, FeedTone.ink)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _reaction() => Semantics(
    button: true,
    label: '${_look.emoji} 모양 바꾸기, 지금은 ${_look.styles}가지 중 ${_look.style + 1}번째',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.select();
        widget.onChanged(_look.restyled);
      },
      child: AskPicture(_look),
    ),
  );

  /// 물음 칸. 낱말에서 줄을 바꾸고 줄이 늘면 따라 커진다.
  Widget _titleField(Color color) {
    final (size, line, weight) = askTitle(_type);
    _title.lines = askLines(_type, _look.text);
    // Flutter가 커서 몫으로 빼는 3을 더해야 그릴 때와 너비가 같다
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 13),
      child: Semantics(
        label: '질문 쓰기',
        child: TextField(
          controller: _title,
          autofocus: true,
          maxLines: null,
          inputFormatters: [
            FilteringTextInputFormatter.singleLineFormatter,
            LengthLimitingTextInputFormatter(_maxTitle),
          ],
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          onChanged: (text) => widget.onChanged(_look.copyWith(text: text)),
          onSubmitted: (_) => widget.onDone(),
          textAlign: TextAlign.center,
          autocorrect: false,
          keyboardAppearance: Brightness.dark,
          scrollPhysics: const NeverScrollableScrollPhysics(),
          cursorColor: color,
          style: askStyle(size, weight, color, height: line / size, text: _look.text),
          strutStyle: StrutStyle(
            fontSize: size,
            height: line / size,
            leadingDistribution: TextLeadingDistribution.even,
            forceStrutHeight: true,
          ),
          decoration: InputDecoration.collapsed(
            hintText: '질문 쓰기...',
            hintStyle: askStyle(size, weight, color.withValues(alpha: .55), height: line / size, text: '가'),
          ),
        ),
      ),
    );
  }

  Widget _emojis() {
    if (_type == StickerType.reaction) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final emoji in _reactionEmojis) _emojiButton(emoji, 32),
            IconButton(
              tooltip: '이모지 더 보기',
              onPressed: () async {
                final emoji = await showEmojiSheet(context);
                if (emoji != null && mounted) widget.onChanged(_look.copyWith(emoji: emoji));
              },
              style: IconButton.styleFrom(
                fixedSize: const Size.square(40),
                padding: EdgeInsets.zero,
                side: const BorderSide(color: AppColors.onSolid, width: 2),
              ),
              icon: const LineIcon(FeedGlyph.plus, size: 20, color: AppColors.onSolid),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 44,
          child: PageView(
            onPageChanged: (page) => setState(() => _page = page),
            children: [
              for (final emojis in _sliderEmojis)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: widget.width * .055),
                  child: Row(children: [for (final emoji in emojis) Expanded(child: _emojiButton(emoji, 26))]),
                ),
            ],
          ),
        ),
        if (!widget.hasKeyboard) ...[
          const SizedBox(height: 8),
          StoryPageDots(count: _sliderEmojis.length, page: _page),
        ],
      ],
    );
  }

  Widget _emojiButton(String emoji, double size) => Semantics(
    button: true,
    selected: emoji == _look.emoji,
    label: emoji,
    excludeSemantics: true,
    onTap: () => widget.onChanged(_look.copyWith(emoji: emoji)),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.select();
        widget.onChanged(_look.copyWith(emoji: emoji));
      },
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Text(
            emoji,
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: size, height: 1.2),
          ),
        ),
      ),
    ),
  );
}

/// 스티커의 그림. 만드는 화면과 보는 화면이 같이 쓴다. [box]는 그릴 칸(pt)이고, 놓인 크기에 맞게 늘어난다.
class AskPicture extends StatelessWidget {
  const AskPicture(this.look, {super.key, this.box});

  final AskLook look;
  final Size? box;

  @override
  Widget build(BuildContext context) => CustomPaint(size: box ?? look.box, painter: _AskPainter(look, box ?? look.box));
}

class _AskPainter extends CustomPainter {
  const _AskPainter(this.look, this.box);

  final AskLook look;
  final Size box;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / box.width, size.height / box.height);
    look.paintIn(canvas, box);
  }

  @override
  bool shouldRepaint(_AskPainter old) => old.look != look || old.box != box;
}

/// 누를 때마다 다음 색으로 바뀌는 단추.
class StoryRestyle extends StatelessWidget {
  const StoryRestyle(this.look, {super.key, required this.onChanged});

  final AskLook look;
  final ValueChanged<AskLook> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '색 바꾸기, 지금은 ${look.styles}가지 중 ${look.style + 1}번째',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.select();
        onChanged(look.restyled);
      },
      child: const SizedBox(width: 44, height: 44, child: Center(child: StoryWheel())),
    ),
  );
}

/// 도구를 쓰는 동안 사진 판을 덮는 어두운 막.
class StoryVeil extends StatelessWidget {
  const StoryVeil({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(20)),
    child: const SizedBox.expand(),
  );
}
