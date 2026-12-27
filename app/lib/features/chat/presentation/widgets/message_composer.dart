import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/pick_photos.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../emoticon/domain/entities/emoticon.dart';
import '../../../emoticon/presentation/widgets/emoticon_picker.dart';
import '../../../game/presentation/game_labels.dart' show createPath;
import '../../domain/entities/chat.dart';
import 'message_quote.dart';

const _addPath = 'M12 5v14M5 12h14';
const _smilePath = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M9 10v.1M15 10v.1M8.5 14a4 4 0 0 0 7 0';
const _closePath = 'M6 6l12 12M18 6L6 18';
const _sendPath = 'M5 12h14M13 6l6 6-6 6';

// 서버(ChatMessageRequest, FilePurpose.CHAT_IMAGE, CHAT_FILE)의 한도와 같다
const _maxLength = 1000;
const _maxFiles = 5;
const _maxFileBytes = 10 * 1024 * 1024;
const _documentTypes = {'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'hwp', 'hwpx'};

enum _Added { photo, file, game }

/// 화면 아래의 메시지 칸. 사진과 파일은 고르면 바로 보내고, 이모티콘은 크게 보인 뒤 한 번 더 누르면 보낸다.
class MessageComposer extends StatefulWidget {
  const MessageComposer({
    super.key,
    required this.room,
    required this.reply,
    required this.onCancelReply,
    required this.onSend,
  });

  final ChatRoom room;

  /// 답장할 메시지.
  final ChatReply? reply;
  final VoidCallback onCancelReply;

  final void Function(String content, {List<PickedFile> photos, List<PickedFile> documents, Emoticon? emoticon}) onSend;

  @override
  State<MessageComposer> createState() => MessageComposerState();
}

class MessageComposerState extends State<MessageComposer> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _picking = false;

  /// 이모티콘 고르는 곳을 열었는지와, 보내기 전에 크게 보이는 것.
  bool _isChoosing = false;
  Emoticon? _emoticon;

  @override
  void initState() {
    super.initState();
    // 키보드와 이모티콘을 함께 보이면 대화가 가려진다
    _focus.addListener(() {
      if (_focus.hasFocus && _isChoosing) setState(() => _isChoosing = false);
    });
  }

  @override
  void didUpdateWidget(MessageComposer old) {
    super.didUpdateWidget(old);
    // 답장을 고르면 바로 적을 수 있게 한다
    if (widget.reply != null && widget.reply != old.reply) _focus.requestFocus();
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _toggleChoosing() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isChoosing = !_isChoosing;
      _emoticon = null;
    });
  }

  /// 이모티콘 고르는 곳과 키보드를 내린다. 대화를 누를 때도 부른다.
  void close() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isChoosing = false;
      _emoticon = null;
    });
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

  Future<void> _add() async {
    // 초점이 남아 있으면 고르고 난 뒤에 키보드가 다시 올라온다
    FocusManager.instance.primaryFocus?.unfocus();
    final added = await showChoiceSheet<_Added>(
      context,
      title: '무엇을 보낼까요?',
      choices: const [
        (value: _Added.photo, label: '사진', detail: null),
        (value: _Added.file, label: '파일', detail: 'PDF, 문서, 발표 자료, 표, 한글 파일'),
        (value: _Added.game, label: '미니게임', detail: '이 채팅방 사람들과 같이 해요'),
      ],
    );
    if (added == null || !mounted) return;
    if (added == _Added.game) {
      await context.push(createPath(chatRoomId: widget.room.id));
      return;
    }
    final isPhoto = added == _Added.photo;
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
    // 안드로이드의 뒤로 가기는 이모티콘만 닫는다. PopScope는 뒤로 밀기가 화면을 바로 닫지 않게 하고,
    // iOS에서는 밀어서 뒤로 가기가 막히므로 켜지 않는다
    final blocksPop = _isChoosing && Theme.of(context).platform == TargetPlatform.android;
    return BackButtonListener(
      onBackButtonPressed: _closeOnBack,
      child: PopScope(
        canPop: !blocksPop,
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.colors.strokeWeak)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s8),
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
              _row(context),
              if (_isChoosing)
                EmoticonPicker(
                  picked: _emoticon,
                  onPick: (it) => it.id == _emoticon?.id ? _sendEmoticon(it) : setState(() => _emoticon = it),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 누구의 어떤 말에 답하는지.
  Widget _replying(ChatReply reply) => Padding(
    padding: const EdgeInsets.only(left: AppSpace.s12, bottom: AppSpace.s4),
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
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.bubble),
      borderSide: BorderSide.none,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppSpace.s4,
      children: [
        IconButton(
          tooltip: '사진이나 파일, 미니게임 보내기',
          onPressed: _picking ? null : _add,
          icon: LineIcon(_addPath, color: colors.fgMuted),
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
              hintText: '메시지를 적어 보세요',
              hintStyle: style?.copyWith(color: colors.fgSubtle),
              hintMaxLines: 1,
              counterText: '',
              isDense: true,
              filled: true,
              fillColor: colors.bgNeutralWeak,
              contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
              enabledBorder: border,
              focusedBorder: border,
            ),
          ),
        ),
        IconButton(
          tooltip: _isChoosing ? '이모티콘 닫기' : '이모티콘 고르기',
          onPressed: _toggleChoosing,
          icon: LineIcon(_smilePath, color: _isChoosing ? colors.fgBrand : colors.fgMuted),
        ),
        ListenableBuilder(
          listenable: _text,
          builder: (_, _) {
            final canSend = _emoticon != null || _text.text.trim().isNotEmpty;
            return IconButton(
              tooltip: '보내기',
              onPressed: canSend ? _send : null,
              style: IconButton.styleFrom(
                backgroundColor: colors.fgBrand,
                disabledBackgroundColor: colors.fgBrand.withValues(alpha: .45),
              ),
              icon: const LineIcon(_sendPath, color: AppColors.onSolid),
            );
          },
        ),
      ],
    );
  }
}
