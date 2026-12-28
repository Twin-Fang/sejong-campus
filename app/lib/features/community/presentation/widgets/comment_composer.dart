import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../home/presentation/widgets/home_section.dart' show usesLargeText;
import '../../domain/entities/comment.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';
import '../community_text.dart';
import 'choice_sheet.dart';

const _downPath = 'm6 9 6 6 6-6';
const _sendPath = 'M3 3.5 21.5 12 3 20.5 6 12Z';

// 서버 CommentCreateRequest의 @Size(max = 1000)과 맞춘다
const _maxLength = 1000;

/// 댓글 칸이 하는 일. [isEdit]면 [comment]를 고치고, 아니면 [comment]에 답글을 쓴다. 없으면 새 댓글을 쓴다.
typedef CommentTask = ({Comment comment, bool isEdit});

/// 화면 아래에 붙는 댓글 칸. 이름 표시는 올린 뒤에 바꿀 수 없어서 고칠 때는 보이지 않는다.
class CommentComposer extends StatefulWidget {
  const CommentComposer({
    super.key,
    required this.me,
    required this.initialDisplay,
    required this.controller,
    required this.focusNode,
    required this.task,
    required this.onCancel,
    required this.onSend,
  });

  final Me me;

  /// 처음에 골라 둘 이름 표시.
  final AuthorDisplay initialDisplay;
  final TextEditingController controller;
  final FocusNode focusNode;
  final CommentTask? task;
  final VoidCallback onCancel;
  final Future<void> Function(String content, AuthorDisplay display) onSend;

  @override
  State<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<CommentComposer> {
  late AuthorDisplay _display = widget.initialDisplay;
  bool _busy = false;

  Future<void> _pickDisplay() async {
    final picked = await showChoiceSheet(
      context,
      title: '댓글에 이름을 어떻게 보여 줄까요?',
      selected: _display,
      choices: [
        for (final display in AuthorDisplay.values)
          (value: display, label: display.label, detail: display.nameOf(widget.me)),
      ],
    );
    if (picked != null && mounted) setState(() => _display = picked);
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    await widget.onSend(widget.controller.text, _display);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final task = widget.task;
    final isReply = task != null && !task.isEdit;
    // 글자가 크면 이름이 폭을 다 써서 적는 칸 위로 올린다
    final isLarge = usesLargeText(context);
    final name = task == null || isReply ? _nameButton() : null;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (task != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      task.isEdit ? '댓글을 고치고 있어요' : '${task.comment.author} 님에게 답글을 쓰고 있어요',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  AppLinkButton(label: '그만두기', onPressed: _busy ? null : widget.onCancel),
                ],
              ),
            ),
          Material(
            color: colors.bgNeutralWeak,
            borderRadius: BorderRadius.circular(AppRadius.r4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isLarge) ?name,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!isLarge) ?name,
                    if (isLarge || name == null) const SizedBox(width: AppSpace.s16),
                    Expanded(child: _field(isReply)),
                    ValueListenableBuilder(
                      valueListenable: widget.controller,
                      builder: (_, value, _) {
                        final ready = !_busy && value.text.trim().isNotEmpty;
                        return IconButton(
                          tooltip: '올리기',
                          onPressed: ready ? _send : null,
                          icon: LineIcon(
                            _sendPath,
                            size: 22,
                            filled: true,
                            strokeWidth: 1,
                            color: ready ? colors.fgBrand : colors.fgPlaceholder,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _nameButton() => Semantics(
    button: true,
    label: '댓글에 보일 이름: ${_display.nameOf(widget.me)}. 누르면 바꿔요',
    excludeSemantics: true,
    onTap: _pickDisplay,
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadius.r4),
      onTap: _pickDisplay,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.only(left: AppSpace.s16, right: AppSpace.s8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s2,
          children: [
            Text(_display.label, style: CommunityText.pick),
            LineIcon(_downPath, size: 12, color: context.colors.fgBrand),
          ],
        ),
      ),
    ),
  );

  Widget _field(bool isReply) {
    final style = CommunityText.body;
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      minLines: 1,
      maxLines: 5,
      maxLength: _maxLength,
      style: style,
      decoration: InputDecoration(
        hintText: isReply ? '답글을 적어 보세요' : '댓글을 적어 보세요',
        hintStyle: style.copyWith(color: context.colors.fgSubtle),
        counterText: '',
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
        border: InputBorder.none,
      ),
    );
  }
}
