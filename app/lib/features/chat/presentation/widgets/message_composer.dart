import 'dart:async';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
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
const _sendPath = 'M5 12h14M13 6l6 6-6 6';

// 서버(ChatMessageRequest, FilePurpose.CHAT_IMAGE, CHAT_FILE)의 한도와 같다
const _maxLength = 1000;
const _maxFiles = 5;
const _maxFileBytes = 10 * 1024 * 1024;
const _documentTypes = {'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'hwp', 'hwpx'};

// 자판 위의 도구 줄만 뜬 것은 자판의 높이로 치지 않는다
const _leastKeyboard = 200.0;

/// 자판 자리에 여는 판.
enum _Panel { add, emoticon }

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

  _Panel? _panel;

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
      if (_focus.hasFocus && _panel != null) _leaving = Timer(AppMotion.slow, () => _show(null));
    });
  }

  // Scaffold가 자판의 높이를 빼고 주므로 화면에서 바로 읽는다
  @override
  void didChangeMetrics() {
    final view = View.of(context);
    final before = _inset;
    setState(() => _inset = view.viewInsets.bottom / view.devicePixelRatio);
    if (_panel == null) {
      if (_inset > before && _inset > _leastKeyboard) _keyboard = _inset;
    } else if (_leaving != null && _inset >= _keyboard) {
      _show(null);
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

  void _show(_Panel? panel) {
    _leaving?.cancel();
    _leaving = null;
    setState(() {
      _panel = panel;
      _emoticon = null;
    });
  }

  void _toggle(_Panel panel) {
    if (_panel == panel) return close();
    FocusManager.instance.primaryFocus?.unfocus();
    _show(panel);
  }

  /// 판과 자판을 내린다. 대화를 누를 때도 부른다.
  void close() {
    FocusManager.instance.primaryFocus?.unfocus();
    _show(null);
  }

  // 위에 창이나 다른 화면이 있으면 뒤로 가기는 그쪽의 것이다
  Future<bool> _closeOnBack() async {
    if (_panel == null || !(ModalRoute.of(context)?.isCurrent ?? false)) return false;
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
    close();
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
    final blocksPop = _panel != null && Theme.of(context).platform == TargetPlatform.android;
    return BackButtonListener(
      onBackButtonPressed: _closeOnBack,
      child: PopScope(
        canPop: !blocksPop,
        child: Padding(
          padding: const EdgeInsets.only(top: ChatSize.writeTop),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.reply case final reply?) _replying(reply),
              if (_emoticon case final emoticon?)
                EmoticonPreview(
                  emoticon: emoticon,
                  onSend: () => _sendEmoticon(emoticon),
                  onClose: () => setState(() => _emoticon = null),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: ChatSize.writeSide),
                child: _row(context),
              ),
              SizedBox(
                height: _panel == null
                    ? max(ChatSize.writeBottom, _safe - ChatSize.writeIntoSafe - _inset)
                    : ChatSize.writeBottom,
              ),
              if (_panel case final panel?) _panelBox(context, panel),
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

  /// 판. 자판이 내려가거나 올라오는 동안에는 자판이 비운 만큼만 보여 입력 칸이 제자리에 있다.
  Widget _panelBox(BuildContext context, _Panel panel) {
    return ClipRect(
      child: SizedBox(
        height: max(0, _keyboard - _inset),
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: _keyboard,
          maxHeight: _keyboard,
          child: Padding(
            padding: EdgeInsets.fromLTRB(AppSpace.s8, 0, AppSpace.s8, _safe),
            child: switch (panel) {
              _Panel.emoticon => EmoticonPicker(
                picked: _emoticon,
                onPick: (it) => it.id == _emoticon?.id ? _sendEmoticon(it) : setState(() => _emoticon = it),
              ),
              _Panel.add => _AddPanel([
                (label: '사진', icon: _photoPath, onTap: () => _pick(isPhoto: true)),
                (label: '파일', icon: documentPath, onTap: () => _pick(isPhoto: false)),
                (label: '미니게임', icon: _gamePath, onTap: () => _go(createPath(chatRoomId: widget.room.id))),
                if (widget.meetPath case final path?) (label: '약속', icon: calendarPath, onTap: () => _go(path)),
              ]),
            },
          ),
        ),
      ),
    );
  }

  void _go(String path) {
    close();
    context.push(path);
  }

  /// 누구의 어떤 말에 답하는지.
  Widget _replying(ChatReply reply) => Padding(
    padding: const EdgeInsets.only(left: AppSpace.s28, right: AppSpace.s14, bottom: AppSpace.s6),
    child: Row(
      spacing: AppSpace.s8,
      children: [
        Expanded(
          child: MergeSemantics(
            child: MessageQuote(reply: reply, room: widget.room),
          ),
        ),
        IconButton(
          tooltip: '답장 그만두기',
          onPressed: widget.onCancelReply,
          icon: LineIcon(_closePath, size: 20, color: context.colors.fgMuted),
        ),
      ],
    ),
  );

  Widget _row(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyLarge
        ?.copyWith(fontSize: ChatSize.bubbleFont, height: ChatSize.bubbleLine, fontWeight: AppFont.regular);
    final isAdding = _panel == _Panel.add, isChoosing = _panel == _Panel.emoticon;
    Widget circle(String path, {required Color color, required Color ink}) => Container(
      width: ChatSize.send,
      height: ChatSize.send,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: LineIcon(path, size: 20, color: ink),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: ChatSize.writeHeight),
      padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: (ChatSize.writeHeight - ChatSize.button) / 2),
      decoration: BoxDecoration(
        color: colors.bgNeutralWeak,
        borderRadius: BorderRadius.circular(ChatSize.writeRadius),
        border: Border.all(color: colors.strokeWeak, strokeAlign: BorderSide.strokeAlignOutside),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            tooltip: isAdding ? '닫기' : '사진이나 파일, 미니게임 보내기',
            style: _buttonStyle,
            onPressed: _picking ? null : () => _toggle(_Panel.add),
            icon: AnimatedRotation(
              turns: isAdding ? 1 / 8 : 0,
              duration: AppMotion.of(context, AppMotion.fast),
              child: circle(_addPath, color: colors.bgFloating, ink: colors.fgNeutral),
            ),
          ),
          Expanded(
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
                hintText: '메시지 입력',
                hintStyle: style?.copyWith(color: colors.fgSubtle),
                hintMaxLines: 1,
                counterText: '',
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s2, vertical: 13),
              ),
            ),
          ),
          IconButton(
            tooltip: isChoosing ? '이모티콘 닫기' : '이모티콘 고르기',
            style: _buttonStyle,
            onPressed: () => _toggle(_Panel.emoticon),
            icon: LineIcon(_smilePath, size: 26, color: isChoosing ? colors.fgBrand : colors.fgMuted),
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
      ),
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

/// 더하기를 누르면 자판 자리에 나오는 판. 한 줄에 네 개씩 놓는다.
class _AddPanel extends StatelessWidget {
  const _AddPanel(this.items);

  final List<_Addable> items;

  @override
  Widget build(BuildContext context) => GridView(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s20),
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 4,
      mainAxisExtent: max(ChatSize.addRow, ChatSize.addCircle + MediaQuery.textScalerOf(context).scale(36)),
    ),
    children: [
      for (final (:label, :icon, :onTap) in items)
        MergeSemantics(
          child: Semantics(
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.r3),
              onTap: onTap,
              child: Column(
                spacing: AppSpace.s6,
                children: [
                  Container(
                    width: ChatSize.addCircle,
                    height: ChatSize.addCircle,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: context.colors.bgNeutralWeak, shape: BoxShape.circle),
                    child: LineIcon(icon),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontSize: ChatSize.addFont, color: context.colors.fgNeutral),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
