import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../chat_sizes.dart';
import 'floating_card.dart';

const _hornPath = 'M4.5 10v4h3l8.5 4.5v-13L7.5 10ZM8.5 14l1 5h2.5l-.8-3.6M19 9.5a3.5 3.5 0 0 1 0 5';
const _openPath = 'M6 9.5l6 6 6-6';
const _closePath = 'M6 14.5l6-6 6 6';

/// 대화 위에 뜬 공지. 대화는 그 뒤로 지나간다. 누르면 글을 다 보이고 내릴 수 있다.
class PinnedNotice extends StatefulWidget {
  const PinnedNotice({super.key, required this.pin, required this.onUnpin});

  final ChatPin pin;

  /// 닫은 방이면 null이고 내릴 수 없다.
  final VoidCallback? onUnpin;

  @override
  State<PinnedNotice> createState() => _PinnedNoticeState();
}

class _PinnedNoticeState extends State<PinnedNotice> {
  bool _isOpen = false;

  @override
  void didUpdateWidget(PinnedNotice old) {
    super.didUpdateWidget(old);
    if (old.pin.message.id != widget.pin.message.id) _isOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (:message, :by) = widget.pin;
    return FloatingCard(
      child: Semantics(
        button: true,
        label: '고정한 공지',
        expanded: _isOpen,
        child: InkWell(
          onTap: () => setState(() => _isOpen = !_isOpen),
          child: ConstrainedBox(
            // 긴 공지를 펴도 대화가 보이게 화면의 3분의 1까지만 자란다
            constraints: BoxConstraints(
              minHeight: ChatSize.cardHeight,
              maxHeight: MediaQuery.sizeOf(context).height / 3,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s12),
              child: Row(
                crossAxisAlignment: _isOpen ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                spacing: AppSpace.s8,
                children: [
                  const LineIcon(_hornPath, size: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          keepWords(previewText(message)),
                          maxLines: _isOpen ? null : 1,
                          overflow: _isOpen ? null : TextOverflow.ellipsis,
                          style: textTheme.bodyLarge?.copyWith(
                            fontSize: ChatSize.cardFont,
                            height: 20 / 14,
                            fontWeight: AppFont.regular,
                          ),
                        ),
                        if (_isOpen && by.isNotEmpty)
                          Text(
                            '${isAnonymous(by) ? by : shortName(by)} 님이 고정했어요',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(color: context.colors.fgMuted),
                          ),
                        if (_isOpen && widget.onUnpin != null)
                          AppLinkButton(label: '공지 내리기', onPressed: widget.onUnpin!),
                      ],
                    ),
                  ),
                  LineIcon(_isOpen ? _closePath : _openPath, size: 20, color: context.colors.fgMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
