import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/pick_photos.dart';
import '../../domain/entities/chat.dart';

const _photoPath =
    'M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM4.500 16l4.500-4.500 3.500 3.500 2.500-2.500 4.500 4.500M15.500 9v.1';
const _sendPath = 'M5 12h14M13 6l6 6-6 6';

// 서버(ChatMessageRequest, FilePurpose.CHAT_IMAGE)의 한도와 같다
const _maxLength = 1000;
const _maxPhotos = 5;
const _maxPhotoBytes = 10 * 1024 * 1024;

/// 화면 아래의 메시지 칸. 사진은 고르면 바로 보낸다.
class MessageComposer extends StatefulWidget {
  const MessageComposer({super.key, required this.onSend});

  final void Function(String content, List<PickedPhoto> photos) onSend;

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  final _text = TextEditingController();
  bool _picking = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    widget.onSend(_text.text.trim(), const []);
    _text.clear();
  }

  Future<void> _pick() async {
    setState(() => _picking = true);
    try {
      final files = await pickPhotos();
      final photos = [for (final file in files.take(_maxPhotos)) (name: file.name, bytes: await file.readAsBytes())];
      if (!mounted) return;
      if (files.length > _maxPhotos) {
        showErrorNotice(context, '사진은 $_maxPhotos장까지 보낼 수 있어요.');
      } else if (photos.any((photo) => photo.bytes.length > _maxPhotoBytes)) {
        showErrorNotice(context, '사진 하나에 10MB까지 보낼 수 있어요.');
      } else if (photos.isNotEmpty) {
        widget.onSend('', photos);
      }
    } on PlatformException {
      if (mounted) showErrorNotice(context, '사진을 가져오지 못했어요. 다시 골라 주세요.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.bubble),
      borderSide: BorderSide.none,
    );
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.strokeWeak)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: AppSpace.s4,
        children: [
          IconButton(
            tooltip: '사진 보내기',
            onPressed: _picking ? null : _pick,
            icon: LineIcon(_photoPath, color: colors.fgMuted),
          ),
          Expanded(
            child: TextField(
              controller: _text,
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
          ListenableBuilder(
            listenable: _text,
            builder: (_, _) {
              final canSend = _text.text.trim().isNotEmpty;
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
      ),
    );
  }
}
