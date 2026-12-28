import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/save_photo.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/story_sticker.dart';
import '../ask_face.dart';
import '../feed_tone.dart';
import '../photo_tools.dart';
import '../story_art.dart';
import '../story_ask.dart';
import '../story_ink.dart';
import '../story_stickers.dart';
import '../story_style.dart';
import 'story_ask_tool.dart';
import 'story_board.dart';
import 'story_draw_tool.dart';
import 'story_frame_tool.dart';
import 'story_link_tool.dart';
import 'story_mention_tool.dart';
import 'story_photo_tools.dart';
import 'story_sticker_sheet.dart';
import 'story_text_tool.dart';
import 'story_tool_parts.dart';
import 'upload_parts.dart';

enum _Tool { text, stickers, frame, draw, filter, background, ask }

/// 얹는 사진의 긴 쪽.
const _stickerSide = 1280;

/// 스티커 판이 사진 판의 위에서 떨어진 거리.
const _sheetTop = 181.0;

/// 스토리 꾸미기. 사진 판은 올릴 사진과 똑같이 그리고, 그 위에 도구를 놓는다.
/// 사진 판의 너비와, 사진 판의 위부터 화면 아래까지의 높이를 받는다.
class StoryEditor extends StatefulWidget {
  const StoryEditor({
    super.key,
    required this.photo,
    required this.art,
    required this.onArt,
    required this.onBusy,
    required this.onClose,
    required this.say,
    required this.name,
    required this.face,
    required this.avatar,
    required this.officialName,
  });

  /// 아직 풀지 못했으면 null이다.
  final StoryPhoto? photo;
  final StoryArt art;
  final ValueChanged<StoryArt> onArt;

  /// 도구를 쓰거나 끄는 동안 true다. 아래의 올리기 줄을 감춘다.
  final ValueChanged<bool> onBusy;
  final VoidCallback onClose;

  /// 한마디를 적는 칸.
  final TextEditingController say;

  /// 끄는 동안 보이는 이름과 얼굴.
  final String name;
  final Widget face;

  /// 질문 스티커 위의 얼굴. 단체면 이름의 첫 글자를 쓰고 언급을 뺀다. 내 이름으로 올리면 [officialName]이 null이다.
  final ProfileFace avatar;
  final String? officialName;

  @override
  State<StoryEditor> createState() => StoryEditorState();
}

class StoryEditorState extends State<StoryEditor> {
  final _text = StoryTextController();
  final _caption = TextEditingController();
  _Tool? _tool;
  StoryItem? _draft;
  StoryDrag? _drag;
  StoryBrush _brush = firstBrush;
  Stroke? _live;
  bool _isOpen = false, _isPicking = false, _hasPicked = false, _hasMenu = false, _isSaving = false;

  /// 사진 판의 너비와 글자 도구 막대가 놓인 높이. 줄을 나눌 때 쓴다.
  double _width = 0, _bar = 0;

  double get _scale => _width / storySize.width;

  @override
  void dispose() {
    _text.dispose();
    _caption.dispose();
    clearInk();
    super.dispose();
  }

  @override
  void didUpdateWidget(StoryEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.officialName != widget.officialName || oldWidget.avatar != widget.avatar) _changeFaces();
  }

  Future<AskFace> _askFace() async => widget.officialName == null
      ? await loadAskFace(context, widget.avatar)
      : (image: null, letter: widget.officialName!.characters.first, isPhoto: false);

  /// 올릴 이름을 바꾸면 이미 놓은 질문의 얼굴도 바꾼다.
  Future<void> _changeFaces() async {
    if (widget.art.asks.isEmpty) return;
    final face = await _askFace();
    if (!mounted) return;
    var art = widget.art;
    for (final item in art.asks) {
      art = art.put(item.copyWith(look: (item.look as AskLook).copyWith(face: face)));
    }
    widget.onArt(art);
  }

  /// 답하는 스티커를 만든다. 하나씩만 얹는 것이 이미 있으면 그것을 고친다.
  Future<void> _ask(StickerType type) async {
    final placed = widget.art.asks.where((item) => (item.look as AskLook).type == type).toList();
    if (placed.length >= type.limit) {
      if (type.limit == 1) return _edit(placed.single);
      showErrorNotice(context, '${type.label}${type == StickerType.link ? '는' : '은'} ${type.limit}개까지 얹을 수 있어요.');
      return _use(null);
    }
    final face = type == StickerType.question ? await _askFace() : null;
    if (!mounted) return;
    final item = StoryItem(
      AskLook(
        type,
        text: type == StickerType.question ? askAnything : '',
        options: type == StickerType.poll ? pollDefaults : const [],
        emoji: type == StickerType.reaction || type == StickerType.slider ? '😍' : '',
        face: face,
      ),
    );
    if (type != StickerType.question) return _edit(item);
    // 질문은 적힌 글로 바로 놓고, 누르면 고친다
    widget.onArt(widget.art.put(_settle(item)));
    _use(null);
  }

  void _edit(StoryItem item) {
    _use(_Tool.ask);
    setState(() => _draft = item);
  }

  /// 고친 것은 있던 자리에, 새것은 만들던 자리에 놓는다. 여러 개면 조금씩 아래에 놓는다.
  StoryItem _settle(StoryItem item) {
    final look = item.look as AskLook, top = askTop(look.type);
    if (widget.art.find(item.id) != null) {
      final most = min(storySize.width / look.size.width, storySize.height / look.size.height);
      return item.copyWith(at: item.at.copyWith(scale: min(item.at.scale, most)));
    }
    final same = widget.art.asks.where((it) => askTop((it.look as AskLook).type) == top).length;
    return item.copyWith(
      at: Placed(center: Offset(storySize.width / 2, (top + same * 44) * askUnit + look.size.height / 2)),
    );
  }

  /// 비운 것은 처음의 글로 채우거나 뺀다.
  void _doneAsking(StoryItem item, AskLook look) {
    final text = look.text.trim(), url = toLink(look.url);
    if (look.type == StickerType.link && url == null || look.type == StickerType.mention && look.memberId == null) {
      return _use(null);
    }
    final options = [
      for (final (index, option) in look.options.indexed)
        if (option.trim().isNotEmpty) option.trim() else ?pollDefaults.elementAtOrNull(index),
    ];
    widget.onArt(
      widget.art.put(
        _settle(
          item.copyWith(
            look: look.copyWith(
              text: text.isEmpty && look.type == StickerType.question ? askAnything : text,
              url: url,
              options: options,
            ),
          ),
        ),
      ),
    );
    _use(null);
  }

  void _use(_Tool? tool) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _tool = tool;
      _isPicking = _hasPicked = _hasMenu = false;
      if (tool == null) _draft = null;
    });
    widget.onBusy(tool != null);
  }

  /// 뒤로 가기. 쓰던 도구가 있으면 그것만 닫고 true를 준다.
  bool closeTool() {
    if (_isPicking) {
      setState(() => _isPicking = false);
    } else if (_tool != null) {
      _done();
    } else {
      return false;
    }
    return true;
  }

  void _write([StoryItem? item]) {
    if (widget.photo == null) return;
    final written = item ?? StoryItem(TextLook());
    _text.text = (written.look as TextLook).text;
    _use(_Tool.text);
    setState(() => _draft = written);
  }

  /// 쓴 것을 얹는다. 비었으면 지운다. 고친 것은 있던 자리로 돌아간다.
  void _done() {
    if (_draft case StoryItem(look: final AskLook look)) return _doneAsking(_draft!, look);
    if (_draft case final draft?) {
      final before = widget.art.find(draft.id)?.at;
      final item = draft.look is TextLook ? StoryTextTool.lay(draft, _bar, _scale) : draft;
      widget.onArt(
        item.look is TextLook && (item.look as TextLook).text.trim().isEmpty
            ? widget.art.remove(item.id)
            : widget.art.put(before == null ? item : item.copyWith(at: before)),
      );
    }
    _use(null);
  }

  void _onTap(StoryItem? item) {
    if (_tool != null) return;
    if (_hasMenu) return setState(() => _hasMenu = false);
    // 한마디를 적는 중이었으면 자판만 내린다
    if (MediaQuery.viewInsetsOf(context).bottom > 0) return FocusManager.instance.primaryFocus?.unfocus();
    switch (item?.look) {
      case null || TextLook():
        _write(item);
      case AskLook():
        _edit(item!);
      case final FrameLook look:
        _frame(item!.copyWith(look: look, at: const Placed()));
      case final StyledLook look:
        AppHaptics.select();
        // 누를 때마다 모양이 바뀐다
        widget.onArt(widget.art.put(item!.copyWith(look: look.next)));
    }
  }

  void _frame(StoryItem item) {
    _caption.text = (item.look as FrameLook).caption;
    _use(_Tool.frame);
    setState(() => _draft = item);
  }

  /// 판에서 고른 스티커를 가운데에 얹는다.
  Future<void> _stick() async {
    _use(_Tool.stickers);
    final pick = await showStickerSheet(
      context,
      top: MediaQuery.viewPaddingOf(context).top + _sheetTop,
      hasMention: widget.officialName == null,
    );
    if (!mounted) return;
    if (pick case AskPick(:final type)) return _ask(type);
    final look = switch (pick) {
      null || AskPick() => null,
      EmojiPick(:final value) => EmojiLook(value),
      CharacterPick(:final avatar) => CharacterLook(avatar, await _asset(CharacterLook.asset(avatar))),
      KindPick(kind: StickerKind.time) => TimeLook(DateTime.now()),
      KindPick(kind: StickerKind.date) => DateLook(DateTime.now()),
      KindPick(:final kind) => await _photoLook(isFrame: kind == StickerKind.frame),
    };
    if (!mounted) return;
    if (look is FrameLook) return _frame(StoryItem(look));
    if (look != null) widget.onArt(widget.art.put(StoryItem(look)));
    _use(null);
  }

  Future<ui.Image> _asset(String asset) async =>
      decodePhoto((await rootBundle.load(asset)).buffer.asUint8List(), _stickerSide);

  Future<StoryLook?> _photoLook({required bool isFrame}) async {
    final photo = (await pickPhotoDrafts(context, max: 1)).firstOrNull;
    if (photo == null) return null;
    final image = await decodePhoto(photo.bytes, _stickerSide);
    return isFrame ? FrameLook(image, takenAt(photo.bytes) ?? DateTime.now()) : PhotoLook(image);
  }

  Future<void> _save() async {
    final photo = widget.photo;
    if (photo == null || _isSaving) return;
    setState(() {
      _hasMenu = false;
      _isSaving = true;
    });
    final picture = await renderStory(photo, widget.art);
    if (mounted) await savePhoto(context, picture.bytes);
    if (mounted) setState(() => _isSaving = false);
  }

  void _pickColor(Color color) {
    setState(() {
      _hasPicked = true;
      _isPicking = false;
      if (_draft case StoryItem(look: final TextLook look)) {
        _draft = _draft!.copyWith(look: look.copyWith(color: color));
      } else if (_tool == _Tool.background) {
        widget.onArt(StoryBackgroundTool.paint(widget.art, widget.photo!, color));
      } else {
        _brush = (pen: _brush.pen, color: color, size: _brush.size);
      }
    });
  }

  void _startPicking() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isPicking = true);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final board = box.maxWidth * 16 / 9, keyboard = MediaQuery.viewInsetsOf(context).bottom;
      _width = box.maxWidth;
      _bar = StoryTextTool.barOf(board, box.maxHeight - keyboard, hasKeyboard: keyboard > 0);
      final draft = switch (_draft) {
        final StoryItem draft when draft.look is TextLook => StoryTextTool.lay(draft, _bar, _scale),
        final draft => draft,
      };
      final photo = widget.photo, drag = _drag, isIdle = _tool == null && drag == null;
      // 버릴 것은 작아진다
      final ask = switch (draft?.look) {
        final AskLook look => look,
        _ => null,
      };
      final art = drag != null && drag.isOver
          ? _shrunk(drag.id)
          : ask == null
          ? widget.art
          : widget.art.remove(draft!.id);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: board,
            child: StoryBoard(
              photo: photo,
              art: widget.art,
              shown: art,
              onArt: widget.onArt,
              draft: _isPicking || ask != null ? null : draft,
              live: _live,
              isStill: _tool != null && _tool != _Tool.background || _isPicking,
              isMovable: _tool == _Tool.background,
              onTap: _onTap,
              onDrag: (drag) {
                setState(() => _drag = drag);
                widget.onBusy(drag != null || _tool != null);
              },
            ),
          ),
          if (drag != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: board,
              child: StoryDragGuide(name: widget.name, face: widget.face, say: widget.say.text, isOver: drag.isOver),
            ),
          if (isIdle) ...[
            Positioned(top: 0, left: 0, right: 0, height: board, child: _Shade(widget.art)),
            Positioned(
              top: 12,
              left: 11.5,
              child: UploadRoundButton(label: '닫기', icon: FeedGlyph.close, onTap: widget.onClose, iconSize: 20),
            ),
            Positioned(top: 12, right: 11.5, child: _tools()),
            if (_hasMenu) Positioned(top: widget.officialName == null ? 269.5 : 217.5, right: 62, child: _menu()),
            Positioned(
              left: 20,
              right: 20,
              bottom: box.maxHeight - board + max(0, keyboard - (box.maxHeight - board)) + 12,
              child: _sayField(),
            ),
          ],
          if (_isPicking && photo != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: board,
              child: StoryColorPicker(photo: photo, art: widget.art, onPicked: _pickColor),
            )
          else if (_tool == _Tool.text && draft != null)
            Positioned.fill(
              child: StoryTextTool(
                item: draft,
                controller: _text,
                width: _width,
                bar: _bar,
                startsWithColors: _hasPicked,
                onChanged: (look) => setState(() => _draft = _draft!.copyWith(look: look)),
                onDropper: _startPicking,
                onDone: _done,
              ),
            )
          else if (ask != null && ask.type == StickerType.mention)
            Positioned.fill(
              child: StoryMentionTool(
                look: ask,
                taken: {
                  for (final item in widget.art.asks)
                    if (item.id != draft!.id) ?(item.look as AskLook).memberId,
                },
                onChanged: _changeAsk,
                onClose: () => _use(null),
                onDone: _done,
              ),
            )
          else if (ask != null && ask.type == StickerType.link)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: min(board, box.maxHeight - keyboard),
              child: StoryLinkTool(look: ask, onChanged: _changeAsk, onClose: () => _use(null), onDone: _done),
            )
          else if (ask != null)
            Positioned.fill(
              child: StoryAskTool(
                key: ValueKey(draft!.id),
                look: ask,
                width: _width,
                visible: box.maxHeight - keyboard,
                hasKeyboard: keyboard > 0,
                onChanged: _changeAsk,
                onDone: _done,
              ),
            )
          else if (_tool == _Tool.filter && photo != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: board,
              child: StoryFilterTool(
                photo: photo,
                value: widget.art.filter,
                onChanged: (filter) => widget.onArt(widget.art.copyWith(filter: filter)),
                onDone: _done,
              ),
            )
          else if (_tool == _Tool.background && photo != null)
            Positioned.fill(
              child: StoryBackgroundTool(
                photo: photo,
                art: widget.art,
                board: board,
                onChanged: widget.onArt,
                onDone: _done,
                onDropper: _startPicking,
              ),
            )
          else if (_tool == _Tool.draw)
            Positioned.fill(
              child: StoryDrawTool(
                brush: _brush,
                onBrush: (brush) => setState(() => _brush = brush),
                width: _width,
                live: _live,
                onLive: (live) => setState(() => _live = live),
                onStroke: (stroke) => widget.onArt(widget.art.copyWith(strokes: [...widget.art.strokes, stroke])),
                onUndo: widget.art.strokes.isEmpty
                    ? null
                    : () => widget.onArt(
                        widget.art.copyWith(strokes: widget.art.strokes.sublist(0, widget.art.strokes.length - 1)),
                      ),
                onDone: _done,
                onDropper: _startPicking,
              ),
            )
          else if (_tool == _Tool.frame && draft != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: board,
              child: StoryFrameTool(
                item: draft,
                controller: _caption,
                scale: _scale,
                onChanged: (look) => setState(() => _draft = _draft!.copyWith(look: look)),
                onClose: () => _use(null),
                onDone: _done,
              ),
            ),
        ],
      );
    },
  );

  void _changeAsk(AskLook look) => setState(() => _draft = _draft!.copyWith(look: look));

  StoryArt _shrunk(String id) {
    final item = widget.art.find(id);
    return item == null ? widget.art : widget.art.put(item.copyWith(at: item.at.copyWith(scale: item.at.scale * .35)));
  }

  Widget _tools() => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 8,
    children: [
      _toolButton('글자', onTap: _write, child: const _Aa()),
      _toolButton(
        '스티커',
        onTap: _stick,
        child: const LineIcon(FeedGlyph.sticker, color: AppColors.onSolid),
      ),
      _toolButton(
        '필터',
        onTap: () => _use(_Tool.filter),
        child: const LineIcon(FeedGlyph.sparkle, filled: true, strokeWidth: 1, color: AppColors.onSolid),
      ),
      _toolButton(
        '그리기',
        onTap: () => _use(_Tool.draw),
        child: const LineIcon(FeedGlyph.scribble, color: AppColors.onSolid),
      ),
      if (_isOpen && widget.officialName == null)
        _toolButton(
          '언급',
          onTap: () => _ask(StickerType.mention),
          child: const LineIcon(FeedGlyph.at, color: AppColors.onSolid),
        ),
      if (_isOpen)
        _toolButton(
          '더 보기',
          onTap: () => setState(() => _hasMenu = !_hasMenu),
          child: const LineIcon(FeedGlyph.dots, strokeWidth: 3, color: AppColors.onSolid),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Semantics(
          button: true,
          expanded: _isOpen,
          label: _isOpen ? '도구 접기' : '도구 더 보기',
          child: GestureDetector(
            onTap: () => setState(() {
              _isOpen = !_isOpen;
              _hasMenu = false;
            }),
            child: Container(
              width: 44,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _roundColor, borderRadius: BorderRadius.circular(14)),
              child: LineIcon(_isOpen ? FeedGlyph.up : FeedGlyph.down, size: 16, color: AppColors.onSolid),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _menu() => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
      child: Container(
        width: 172,
        padding: const EdgeInsets.symmetric(vertical: 3),
        color: const Color(0x8C6E6E69),
        child: Column(
          children: [
            _menuRow('저장하기', FeedGlyph.download, onTap: _save),
            _menuRow('배경색', FeedGlyph.fill, onTap: () => _use(_Tool.background)),
          ],
        ),
      ),
    ),
  );

  Widget _menuRow(String label, String icon, {required VoidCallback onTap}) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          spacing: 13,
          children: [
            LineIcon(icon, color: AppColors.onSolid),
            Expanded(
              child: Text(
                label,
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: storyMaxTextScale),
                style: FeedText.s16.copyWith(fontSize: 15, height: 20 / 15).tint(AppColors.onSolid),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _toolButton(String label, {required VoidCallback onTap, required Widget child}) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.centerRight,
    children: [
      if (_isOpen) Positioned(right: 53, child: _FadingName(label)),
      IconButton(
        tooltip: label,
        onPressed: onTap,
        style: IconButton.styleFrom(
          fixedSize: const Size.square(44),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: _roundColor,
        ),
        icon: child,
      ),
    ],
  );

  Widget _sayField() => TextField(
    controller: widget.say,
    maxLength: storySayLength,
    minLines: 1,
    maxLines: 4,
    textInputAction: TextInputAction.done,
    style: storyTextStyle,
    cursorColor: AppColors.onSolid,
    decoration: InputDecoration(
      hintText: '한마디를 적어 보세요',
      hintStyle: storyTextStyle.copyWith(color: AppColors.onSolid.withValues(alpha: .8)),
      counterText: '',
      border: InputBorder.none,
    ),
  );
}

// 서버 StoryCreateRequest의 @Size와 맞춘다
const storySayLength = 100;

const _roundColor = Color(0x99202428);

class _Shade extends StatelessWidget {
  const _Shade(this.art);

  final StoryArt art;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      foregroundPainter: AsksPainter(art),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: const Stack(children: [StoryShade()]),
      ),
    ),
  );
}

class _Aa extends StatelessWidget {
  const _Aa();

  @override
  Widget build(BuildContext context) => const Text(
    'Aa',
    textScaler: TextScaler.noScaling,
    style: TextStyle(
      fontSize: 21,
      height: 24 / 21,
      letterSpacing: -.5,
      fontWeight: FontWeight.w600,
      color: AppColors.onSolid,
    ),
  );
}

/// 도구를 펼치면 잠깐 보였다 사라지는 이름.
class _FadingName extends StatelessWidget {
  const _FadingName(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 2600),
      builder: (_, time, child) => Opacity(
        opacity: MediaQuery.disableAnimationsOf(context)
            ? (time < 1 ? 1 : 0)
            : min(time / .08, (1 - time) / .2).clamp(0, 1),
        child: child,
      ),
      child: Text(
        name,
        textScaler: TextScaler.noScaling,
        style: FeedText.s12.strong
            .tint(AppColors.onSolid)
            .copyWith(shadows: const [Shadow(color: Color(0x99000000), blurRadius: 4)]),
      ),
    ),
  );
}
