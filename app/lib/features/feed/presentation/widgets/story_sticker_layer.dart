import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../domain/entities/feed_member.dart';
import '../../domain/entities/story.dart';
import '../../domain/entities/story_sticker.dart';
import '../../feed_providers.dart';
import '../photo_tools.dart';
import '../providers/feed_data_providers.dart';
import '../story_ask.dart';
import 'story_ask_tool.dart';

// 서버 StickerTextAnswerRequest의 @Size와 맞춘다
const _maxAnswer = 300;

/// 화면 낭독기로 막대를 한 번에 옮기는 칸.
const _slideStep = 10.0;

/// 손가락으로 누르기 쉬운 가장 작은 크기.
const _minTouch = 44.0;

/// 스토리 사진 위의 답하는 스티커들. 사진이 틀보다 크면 잘린 만큼 함께 잘린다.
class StoryStickerLayer extends StatefulWidget {
  const StoryStickerLayer({
    super.key,
    required this.story,
    required this.author,
    required this.mine,
    required this.onHold,
    required this.onSheet,
    required this.onResults,
  });

  final Story story;
  final FeedMember author;
  final bool mine;

  /// 누르고 있는 동안 스토리를 멈춘다.
  final ValueChanged<bool> onHold;

  /// 창이 열린 동안 스토리를 멈춘다.
  final Future<void> Function(Future<void> Function() open) onSheet;

  /// 내 스토리의 결과를 본다.
  final VoidCallback onResults;

  @override
  State<StoryStickerLayer> createState() => _StoryStickerLayerState();
}

class _StoryStickerLayerState extends State<StoryStickerLayer> {
  ui.Image? _face;

  @override
  void initState() {
    super.initState();
    if (widget.author.official == null && widget.story.stickers.any((it) => it.type == StickerType.question)) {
      _loadFace();
    }
  }

  Future<void> _loadFace() async {
    final asset = await rootBundle.load(widget.author.avatar.asset);
    final face = await decodePhoto(asset.buffer.asUint8List(), 336);
    if (mounted) setState(() => _face = face);
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    child: LayoutBuilder(
      builder: (_, box) {
        final photo = Size(box.maxWidth, box.maxWidth * 16 / 9), top = (box.maxHeight - photo.height) / 2;
        return Stack(
          children: [
            for (final sticker in widget.story.stickers)
              Positioned.fromRect(
                key: ValueKey(sticker.id),
                rect: Rect.fromCenter(
                  center: Offset(sticker.place.x * photo.width, top + sticker.place.y * photo.height),
                  width: sticker.place.width * photo.width,
                  height: sticker.place.height * photo.height,
                ),
                child: Transform.rotate(
                  angle: sticker.place.rotation * pi / 180,
                  child: Listener(
                    onPointerDown: (_) => widget.onHold(true),
                    onPointerUp: (_) => widget.onHold(false),
                    onPointerCancel: (_) => widget.onHold(false),
                    child: _Sticker(
                      storyId: widget.story.id,
                      sticker: sticker,
                      face: (
                        image: _face,
                        letter: widget.author.official == null ? '' : widget.author.name.characters.first,
                      ),
                      mine: widget.mine,
                      onSheet: widget.onSheet,
                      onResults: widget.onResults,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _Sticker extends ConsumerStatefulWidget {
  const _Sticker({
    required this.storyId,
    required this.sticker,
    required this.face,
    required this.mine,
    required this.onSheet,
    required this.onResults,
  });

  final String storyId;
  final StorySticker sticker;
  final AskFace face;
  final bool mine;
  final Future<void> Function(Future<void> Function() open) onSheet;
  final VoidCallback onResults;

  @override
  ConsumerState<_Sticker> createState() => _StickerState();
}

class _StickerState extends ConsumerState<_Sticker> with SingleTickerProviderStateMixin {
  /// 설문에 답하면 비율이 차오른다.
  late final _fill = AnimationController(vsync: this, value: 1);

  /// 끄는 중인 막대의 자리(0~100).
  double? _value;
  bool _isSending = false;

  StorySticker get _sticker => widget.sticker;

  String get _name => _sticker.text.isEmpty ? _sticker.type.label : _sticker.text;

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  /// 실패하면 까닭을 알리고 상태 코드를, 성공하면 null을 돌려준다.
  Future<int?> _attempt(Future<void> Function() action) async {
    setState(() => _isSending = true);
    try {
      await action();
      return null;
    } catch (error) {
      final status = error is AppException ? error.statusCode : null;
      AppHaptics.error();
      if (mounted) {
        showErrorNotice(context, status == 404 ? '지금은 답할 수 없는 스토리예요. 지웠거나 24시간이 지났어요.' : errorMessageOf(error));
      }
      return status ?? 0;
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _change(StorySticker? next) =>
      ref.read(storiesProvider.notifier).changeSticker(widget.storyId, _sticker.id, next);

  Future<void> _vote(int? value) async {
    if (_isSending) return;
    AppHaptics.light();
    final repository = ref.read(feedRepositoryProvider), stories = ref.read(storiesProvider.notifier);
    final isOff = _sticker.type == StickerType.reaction && _sticker.answered;
    final failed = await _attempt(() async {
      final next = isOff
          ? await repository.cancelReaction(widget.storyId, _sticker.id)
          : await repository.answerSticker(widget.storyId, _sticker.id, value);
      if (mounted) _change(next);
    });
    // 다른 기기에서 이미 답했으면 그 답을 받아 보인다
    if (failed == 409) await stories.reloadStickers(widget.storyId).then((_) {}, onError: (_) {});
    if (!mounted) return;
    setState(() => _value = null);
    if (failed == null && _sticker.type == StickerType.poll) {
      _fill
        ..value = 0
        ..animateTo(1, duration: AppMotion.of(context, const Duration(milliseconds: 400)), curve: Curves.easeOutCubic);
    }
  }

  Future<void> _openMention() async {
    final mention = _sticker.mention!;
    void toProfile() => context.push('/members/${mention.memberId}');
    if (!mention.me) return toProfile();
    await widget.onSheet(() async {
      final leaves = await showChoiceSheet(
        context,
        title: '이 스토리에서 나를 언급했어요',
        message: '내 이름을 빼면 이 스토리에서 다시 보이지 않아요.',
        choices: const [(value: false, label: '내 프로필 보기', detail: null), (value: true, label: '내 이름 빼기', detail: null)],
      );
      if (leaves == null || !mounted) return;
      if (!leaves) return toProfile();
      final repository = ref.read(feedRepositoryProvider);
      if (await _attempt(() => repository.removeMention(widget.storyId, _sticker.id)) != null || !mounted) return;
      showNotice(context, '내 이름을 뺐어요');
      _change(null);
    });
  }

  Future<void> _openLink() => widget.onSheet(() async {
    final url = _sticker.url!;
    final opens = await showConfirmDialog(
      context,
      title: '이 주소로 갈까요?',
      message: '세종캠퍼스 밖의 사이트예요. 아는 주소인지 확인해 주세요.\n\n$url',
      confirmLabel: '열기',
    );
    if (opens && mounted) await openLink(context, url);
  });

  Future<void> _openQuestion() => widget.onSheet(() async {
    final sent = await showAppBottomSheet<bool>(
      context,
      builder: (_) => _AnswerSheet(
        title: _name,
        onSend: (text) async =>
            await _attempt(() => ref.read(feedRepositoryProvider).answerQuestion(widget.storyId, _sticker.id, text)) ==
            null,
      ),
    );
    if (sent != true || !mounted) return;
    showNotice(context, '답을 보냈어요');
    _change(_sticker.withAnswer());
  });

  @override
  Widget build(BuildContext context) {
    final box = AskLook.boxOf(_sticker);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: AnimatedBuilder(
              animation: _fill,
              builder: (_, _) => AskPicture(
                AskLook.of(_sticker, widget.face, value: _value, filled: _fill.value),
                box: box,
              ),
            ),
          ),
        ),
        ..._hits(box),
      ],
    );
  }

  List<Widget> _hits(Size box) {
    final StorySticker(:type, :mention, :result, :options, :myValue, :answered) = _sticker;
    final total = result?.count ?? 0, average = result?.average;
    int share(int index) => sharePercent(result?.optionCounts.elementAtOrNull(index) ?? 0, total);
    if (type == StickerType.mention) {
      return [_whole('${mention!.name} 언급${mention.me ? '' : ', 프로필 보기'}', _openMention)];
    }
    if (type == StickerType.link) {
      final host = hostOf(_sticker.url!);
      return [
        _whole('링크 ${_sticker.text.isEmpty || _sticker.text == host ? '' : '${_sticker.text}, '}$host', _openLink),
      ];
    }
    if (widget.mine) {
      final summary = switch (type) {
        StickerType.poll => [for (final (index, option) in options.indexed) '$option ${share(index)}%'].join(', '),
        StickerType.slider => average == null ? '아직 답이 없어요' : '평균 ${average.round()}',
        _ => '$total개',
      };
      return [_whole('$_name 결과 보기, $summary', widget.onResults)];
    }
    return switch (type) {
      StickerType.question => [_whole('$_name, 답 적기', _openQuestion)],
      StickerType.reaction => [_whole('${_sticker.emoji} 공감 $total개', () => _vote(null), isPicked: answered)],
      StickerType.poll => [
        for (final (index, option) in options.indexed)
          Positioned.fill(
            child: Align(
              // 보기의 자리만 누른다
              alignment: Alignment.topLeft,
              child: LayoutBuilder(
                builder: (_, room) {
                  final scale = room.maxWidth / box.width;
                  final top = box.height - pollOptionsHeight(options.length) + pollGap + index * pollStep;
                  return Padding(
                    padding: EdgeInsets.only(left: pollGap * scale, top: top * scale),
                    child: SizedBox(
                      width: (box.width - pollGap * 2) * scale,
                      height: pollHeight * scale,
                      child: _hit('$_name, $option${result == null ? '' : ', ${share(index)}%'}', () {
                        if (myValue != index) _vote(index);
                      }, isPicked: myValue == index),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
      _ when answered => [
        Positioned.fill(
          child: Semantics(
            label: '$_name, 내 답 $myValue, 평균 ${(average ?? 0).round()}',
            // 답한 막대를 눌러도 다음 사진으로 넘어가지 않는다
            child: GestureDetector(excludeFromSemantics: true, behavior: HitTestBehavior.opaque, onTap: () {}),
          ),
        ),
      ],
      _ => [_slide(box)],
    };
  }

  /// 스티커 전체를 누르는 자리. 작은 스티커도 누르기 쉽게 넓힌다.
  Widget _whole(String label, VoidCallback onTap, {bool isPicked = false}) => Positioned.fill(
    child: LayoutBuilder(
      builder: (_, box) => OverflowBox(
        minWidth: max(box.maxWidth, _minTouch),
        maxWidth: max(box.maxWidth, _minTouch),
        minHeight: max(box.maxHeight, _minTouch),
        maxHeight: max(box.maxHeight, _minTouch),
        child: _hit(label, onTap, isPicked: isPicked),
      ),
    ),
  );

  Widget _hit(String label, VoidCallback onTap, {bool isPicked = false}) => Semantics(
    container: true,
    button: true,
    toggled: isPicked ? true : null,
    label: label,
    onTap: onTap,
    child: GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const SizedBox.expand(),
    ),
  );

  Widget _slide(Size box) => Positioned.fill(
    child: LayoutBuilder(
      builder: (_, room) {
        // 돌아간 막대에서도 localPosition은 막대를 따라간다
        double at(Offset spot) =>
            ((spot.dx / room.maxWidth * box.width - sliderFrom) / (sliderTo - sliderFrom) * 100).clamp(0, 100);
        final now = _value ?? 0;
        void step(double value) => setState(() => _value = value.clamp(0, 100));
        return Semantics(
          container: true,
          slider: true,
          label: '$_name ${_sticker.emoji}. 위아래로 밀어 옮기고 두 번 눌러 답해요',
          value: '${now.round()}',
          increasedValue: '${min(100, now + _slideStep).round()}',
          decreasedValue: '${max(0, now - _slideStep).round()}',
          onIncrease: () => step(now + _slideStep),
          onDecrease: () => step(now - _slideStep),
          onTap: () => _vote(now.round()),
          child: RawGestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            gestures: {
              // 옆으로 넘기기와 아래로 닫기보다 먼저 받는다
              EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                EagerGestureRecognizer.new,
                (_) {},
              ),
            },
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) {
                if (!_isSending) setState(() => _value = at(event.localPosition));
              },
              onPointerMove: (event) {
                if (!_isSending && _value != null) setState(() => _value = at(event.localPosition));
              },
              onPointerUp: (_) {
                if (_value case final value?) unawaited(_vote(value.round()));
              },
              onPointerCancel: (_) => setState(() => _value = null),
            ),
          ),
        );
      },
    ),
  );
}

/// 질문에 답을 적는 판. 보냈으면 true로 닫힌다.
class _AnswerSheet extends StatefulWidget {
  const _AnswerSheet({required this.title, required this.onSend});

  final String title;
  final Future<bool> Function(String text) onSend;

  @override
  State<_AnswerSheet> createState() => _AnswerSheetState();
}

class _AnswerSheetState extends State<_AnswerSheet> {
  final _text = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _isSending = true);
    final isSent = await widget.onSend(_text.text.trim());
    if (!mounted) return;
    setState(() => _isSending = false);
    if (isSent) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(keepWords(widget.title), style: textTheme.titleLarge)),
          const SizedBox(height: AppSpace.s6),
          Text(keepWords('스토리를 올린 사람에게 내 이름이 함께 보여요. 한 질문에 5번까지 답할 수 있어요.'), style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s16),
          AppTextField(
            controller: _text,
            hint: '답을 적어 주세요',
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            maxLength: _maxAnswer,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpace.s16),
          AppButton(label: '보내기', onPressed: _isSending || _text.text.trim().isEmpty ? null : _send),
        ],
      ),
    );
  }
}
