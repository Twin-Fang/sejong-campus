import 'dart:async';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/pick_photos.dart';
import '../../../emoticon/domain/entities/emoticon.dart';
import '../../../emoticon/presentation/widgets/emoticon_picker.dart';
import '../../../game/presentation/game_labels.dart' show createPath;
import '../../domain/entities/chat.dart';
import '../chat_icons.dart';
import '../chat_sizes.dart';
import 'message_line.dart' show documentPath;
import 'message_quote.dart';

const _addPath = 'M12 5v14M5 12h14';
const _smilePath = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M9 10v.1M15 10v.1M8.5 14a4 4 0 0 0 7 0';
const _photoPath =
    'M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM4.5 16l4.5-4.5 3.5 3.5 2.5-2.5 4.5 4.5M15.5 9v.1';
const _gamePath = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 4v16M5 8l14 8M19 8 5 16';
const _closePath = 'M6 6l12 12M18 6L6 18';
const _keyboardPath =
    'M4.5 6.5h15a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1h-15a1 1 0 0 1-1-1v-9a1 1 0 0 1 1-1ZM7.5 10.5v.1M10.5 10.5v.1M13.5 10.5v.1M16.5 10.5v.1M8.5 14h7';
const _sendPath = 'M5 12h14M13 6l6 6-6 6';

// 서버(ChatMessageRequest, FilePurpose.CHAT_IMAGE, CHAT_FILE)의 한도와 같다
const _maxLength = 1000;
const _maxFiles = 5;
const _maxFileBytes = 10 * 1024 * 1024;
const _documentTypes = {'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'hwp', 'hwpx'};

// 자판 위의 도구 줄만 뜬 것은 자판의 높이로 치지 않는다
const _leastKeyboard = 200.0;

/// 화면 아래의 메시지 칸. 사진과 파일은 고르면 바로 보내고, 이모티콘은 크게 보인 뒤 한 번 더 누르면 보낸다.
class MessageComposer extends StatefulWidget {
  const MessageComposer({
    super.key,
    required this.room,
    required this.meetPath,
    required this.reply,
    required this.onCancelReply,
    required this.onSend,
  });

  final ChatRoom room;

  /// 약속을 만드는 화면. 만들 수 없는 방이면 null이다.
  final String? meetPath;

  /// 답장할 메시지.
  final ChatReply? reply;
  final VoidCallback onCancelReply;

  final void Function(String content, {List<PickedFile> photos, List<PickedFile> documents, Emoticon? emoticon}) onSend;

  @override
  State<MessageComposer> createState() => MessageComposerState();
}

class MessageComposerState extends State<MessageComposer> with WidgetsBindingObserver {
  /// 마지막으로 본 자판의 높이. 판도 이 높이로 열어 입력 칸이 움직이지 않게 한다.
  static double _keyboard = ChatSize.keyboard;

  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _picking = false;

  /// 자판 자리에 이모티콘 판을 열었다.
  bool _isChoosing = false;

  /// 판을 연 채 글 칸을 눌러 자판이 올라오는 중이다. 다 올라오면 판을 치운다.
  Timer? _leaving;

  /// 지금 자판이 가린 높이.
  double _inset = 0;

  /// 보내기 전에 크게 보이는 이모티콘.
  Emoticon? _emoticon;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focus.addListener(() {
      // 자판이 붙은 기기에서는 화면의 자판이 올라오지 않으므로 기다렸다가 치운다
      if (_focus.hasFocus && _isChoosing) _leaving = Timer(AppMotion.slow, () => _show(false));
    });
  }

  // Scaffold가 자판의 높이를 빼고 주므로 화면에서 바로 읽는다
  @override
  void didChangeMetrics() {
    final view = View.of(context);
    final before = _inset;
    setState(() => _inset = view.viewInsets.bottom / view.devicePixelRatio);
    if (!_isChoosing) {
      if (_inset > before && _inset > _leastKeyboard) _keyboard = _inset;
    } else if (_leaving != null && _inset >= _keyboard) {
      _show(false);
    }
  }

  @override
  void didUpdateWidget(MessageComposer old) {
    super.didUpdateWidget(old);
    // 답장을 고르면 바로 적을 수 있게 한다
    if (widget.reply != null && widget.reply != old.reply) _focus.requestFocus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _leaving?.cancel();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _show(bool isChoosing) {
    _leaving?.cancel();
    _leaving = null;
    setState(() {
      _isChoosing = isChoosing;
      _emoticon = null;
    });
  }

  // 열려 있으면 자판 그림이라 다시 적을 수 있게 한다
  void _toggleEmoticons() {
    if (_isChoosing) return _focus.requestFocus();
    FocusManager.instance.primaryFocus?.unfocus();
    _show(true);
  }

  Future<void> _add() async {
    close();
    final picked = await showModalBottomSheet<VoidCallback>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(ChatSize.addRadius)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (_) => _AddSheet([
        (label: '사진', icon: _photoPath, onTap: () => _pick(isPhoto: true)),
        (label: '파일', icon: documentPath, onTap: () => _pick(isPhoto: false)),
        (label: '미니게임', icon: _gamePath, onTap: () => context.push(createPath(chatRoomId: widget.room.id))),
        if (widget.meetPath case final path?) (label: '약속', icon: calendarPath, onTap: () => context.push(path)),
      ]),
    );
    if (mounted) picked?.call();
  }

  /// 판과 자판을 내린다. 대화를 누를 때도 부른다.
  void close() {
    FocusManager.instance.primaryFocus?.unfocus();
    _show(false);
  }

  // 위에 창이나 다른 화면이 있으면 뒤로 가기는 그쪽의 것이다
  Future<bool> _closeOnBack() async {
    if (!_isChoosing || !(ModalRoute.of(context)?.isCurrent ?? false)) return false;
    close();
    return true;
  }

  void _sendEmoticon(Emoticon emoticon) {
    widget.onSend('', emoticon: emoticon);
    setState(() => _emoticon = null);
  }

  // 이모티콘은 글과 따로 보내므로 적던 글은 그대로 둔다
  void _send() {
    if (_emoticon case final emoticon?) return _sendEmoticon(emoticon);
    widget.onSend(_text.text.trim());
    _text.clear();
  }

  Future<void> _pick({required bool isPhoto}) async {
    setState(() => _picking = true);
    try {
      // 여러 확장자로 거르면 한글 파일(hwp)을 고를 수 없는 기기가 있어, 고른 뒤에 거른다
      final picked = isPhoto ? await pickPhotos() : await FilePicker.pickFiles();
      final error = _problemOf(picked, isPhoto: isPhoto);
      if (error != null) {
        if (mounted) showErrorNotice(context, error);
        return;
      }
      final files = [for (final file in picked) (name: file.name, bytes: await file.readAsBytes())];
      if (!mounted || files.isEmpty) return;
      if (files.any((file) => file.bytes.length > _maxFileBytes)) {
        showErrorNotice(context, '${isPhoto ? '사진' : '파일'} 하나에 10MB까지 보낼 수 있어요.');
      } else {
        isPhoto ? widget.onSend('', photos: files) : widget.onSend('', documents: files);
      }
    } on PlatformException {
      if (mounted) showErrorNotice(context, '${isPhoto ? '사진을' : '파일을'} 가져오지 못했어요. 다시 골라 주세요.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  String? _problemOf(List<PlatformFile> picked, {required bool isPhoto}) {
    if (picked.length > _maxFiles) return isPhoto ? '사진은 $_maxFiles장까지 보낼 수 있어요.' : '파일은 $_maxFiles개까지 보낼 수 있어요.';
    if (!isPhoto && picked.any((file) => !_documentTypes.contains(file.extension?.toLowerCase()))) {
      return 'PDF, 한글, 워드, 엑셀, 파워포인트 파일을 골라 주세요.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    // 안드로이드의 뒤로 가기는 판만 닫는다. PopScope는 뒤로 밀기가 화면을 바로 닫지 않게 하고,
    // iOS에서는 밀어서 뒤로 가기가 막히므로 켜지 않는다
    final blocksPop = _isChoosing && Theme.of(context).platform == TargetPlatform.android;
    return BackButtonListener(
      onBackButtonPressed: _closeOnBack,
      child: PopScope(
        canPop: !blocksPop,
        child: Padding(
          padding: const EdgeInsets.only(top: ChatSize.writeTop),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_emoticon case final emoticon?)
                EmoticonPreview(
                  emoticon: emoticon,
                  onSend: () => _sendEmoticon(emoticon),
                  onClose: () => setState(() => _emoticon = null),
                ),
              AnimatedPadding(
                duration: AppMotion.of(context, AppMotion.fast),
                curve: AppMotion.enter,
                padding: EdgeInsets.symmetric(
                  horizontal: _isChoosing || widget.reply != null ? ChatSize.writeSideWide : ChatSize.writeSide,
                ),
                child: _card(context),
              ),
              SizedBox(
                height: _isChoosing
                    ? ChatSize.writeBottom
                    : max(ChatSize.writeBottom, _safe - ChatSize.writeIntoSafe - _inset),
              ),
              if (_isChoosing) _panelBox(),
            ],
          ),
        ),
      ),
    );
  }

  /// 아래 안전 영역. 자판이 떠 있어도 그대로다.
  double get _safe {
    final view = View.of(context);
    return view.viewPadding.bottom / view.devicePixelRatio;
  }

  /// 이모티콘 판. 자판이 내려가거나 올라오는 동안에는 자판이 비운 만큼만 보여 입력 칸이 제자리에 있다.
  Widget _panelBox() {
    return ClipRect(
      child: SizedBox(
        height: max(0, _keyboard - _inset),
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: _keyboard,
          maxHeight: _keyboard,
          child: Padding(
            padding: EdgeInsets.only(bottom: _safe),
            child: EmoticonPicker(
              picked: _emoticon,
              onPick: (it) => it.id == _emoticon?.id ? _sendEmoticon(it) : setState(() => _emoticon = it),
            ),
          ),
        ),
      ),
    );
  }

  /// 입력 칸. 답장을 적는 동안에는 누구의 어떤 말에 답하는지가 위에 붙어 한 판이 된다.
  Widget _card(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: ChatSize.writeHeight),
      decoration: BoxDecoration(
        color: colors.bgNeutralWeak,
        borderRadius: BorderRadius.circular(ChatSize.writeRadius),
        border: Border.all(color: colors.strokeWeak, strokeAlign: BorderSide.strokeAlignOutside),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.reply case final reply?) _replying(reply),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 1.5,
              vertical: (ChatSize.writeHeight - ChatSize.button) / 2,
            ),
            child: _row(context),
          ),
        ],
      ),
    );
  }

  Widget _replying(ChatReply reply) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: ChatSize.replyHead),
    child: Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(ChatSize.replyLeft, AppSpace.s6, 0, 0),
            child: MergeSemantics(
              child: MessageQuote(reply: reply, room: widget.room),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s6, right: 1.5),
          child: IconButton(
            tooltip: '답장 그만두기',
            style: _buttonStyle,
            onPressed: widget.onCancelReply,
            icon: Container(
              width: ChatSize.replyClose,
              height: ChatSize.replyClose,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: context.colors.bgFloating, shape: BoxShape.circle),
              child: const LineIcon(_closePath, size: 14),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _row(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyLarge
        ?.copyWith(fontSize: ChatSize.bubbleFont, height: ChatSize.bubbleLine, fontWeight: AppFont.regular);
    final isReplying = widget.reply != null;
    Widget circle(String path, {required Color color, required Color ink}) => Container(
      width: ChatSize.send,
      height: ChatSize.send,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: LineIcon(path, size: 20, color: ink),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!isReplying)
          IconButton(
            tooltip: '사진이나 파일, 미니게임 보내기',
            style: _buttonStyle,
            onPressed: _picking ? null : _add,
            icon: circle(_addPath, color: colors.bgFloating, ink: colors.fgNeutral),
          ),
        Expanded(
          key: const ValueKey('text'), // 더하기가 숨고 나타나도 적던 칸을 그대로 쓴다
          child: TextField(
            controller: _text,
            focusNode: _focus,
            minLines: 1,
            maxLines: 4,
            maxLength: _maxLength,
            autocorrect: false,
            textInputAction: TextInputAction.newline,
            style: style,
            decoration: InputDecoration(
              hintText: isReplying ? '답장 메시지 입력' : '메시지 입력',
              hintStyle: style?.copyWith(color: colors.fgSubtle),
              hintMaxLines: 1,
              counterText: '',
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.fromLTRB(
                isReplying ? ChatSize.replyLeft - 1.5 : AppSpace.s2,
                13,
                AppSpace.s2,
                13,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: _isChoosing ? '자판으로 적기' : '이모티콘 고르기',
          style: _buttonStyle,
          onPressed: _toggleEmoticons,
          icon: LineIcon(_isChoosing ? _keyboardPath : _smilePath, size: 26, color: colors.fgMuted),
        ),
        // 보낼 것이 있을 때만 나온다
        ListenableBuilder(
          listenable: _text,
          builder: (context, _) => AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.fast),
            transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
            child: _emoticon == null && _text.text.trim().isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: '보내기',
                    style: _buttonStyle,
                    onPressed: _send,
                    icon: circle(_sendPath, color: colors.fgBrand, ink: AppColors.onSolid),
                  ),
          ),
        ),
      ],
    );
  }
}

final _buttonStyle = IconButton.styleFrom(
  fixedSize: const Size.square(ChatSize.button),
  minimumSize: Size.zero,
  padding: EdgeInsets.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

typedef _Addable = ({String label, String icon, VoidCallback onTap});

/// 더하기를 누르면 아래에서 올라오는 판. 한 줄에 하나씩 놓고, 고른 일을 돌려주며 닫힌다.
class _AddSheet extends StatelessWidget {
  const _AddSheet(this.items);

  final List<_Addable> items;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.only(top: AppSpace.s6, bottom: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: ChatSize.addHandle.width,
              height: ChatSize.addHandle.height,
              decoration: ShapeDecoration(color: context.colors.fgPlaceholder, shape: const StadiumBorder()),
            ),
          ),
          const SizedBox(height: AppSpace.s14),
          for (final (:label, :icon, :onTap) in items)
            MergeSemantics(
              child: Semantics(
                button: true,
                child: InkWell(
                  onTap: () => Navigator.pop(context, onTap),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: ChatSize.addRow),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: ChatSize.addLeft),
                      child: Row(
                        spacing: ChatSize.addGap,
                        children: [
                          LineIcon(icon, size: ChatSize.addIcon),
                          Expanded(
                            child: Text(
                              label,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontSize: ChatSize.addFont, height: 1.3, color: context.colors.fgNeutral),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
