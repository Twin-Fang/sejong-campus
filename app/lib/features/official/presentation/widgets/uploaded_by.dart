import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/official.dart';

const _lockPath = 'M6.5 11h11v9h-11ZM8.5 11V8a3.5 3.5 0 0 1 7 0v3';

/// 단체의 이름으로 실제로 올린 학생. 맡지 않은 학생에게는 [uploader]가 오지 않아 보이지 않는다.
/// 줄이 짧은 댓글([isComment])에는 누가 남겼는지만 적는다. 어두운 화면에서는 [color]로 밝힌다.
class UploadedBy extends StatelessWidget {
  const UploadedBy(this.uploader, {super.key, this.isComment = false, this.color});

  final Uploader? uploader;
  final bool isComment;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final uploader = this.uploader;
    if (uploader == null) return const SizedBox.shrink();
    final who = uploader.me ? '내가' : '${uploader.name} 님이', color = this.color ?? context.colors.fgMuted;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      child: Row(
        spacing: AppSpace.s6,
        children: [
          LineIcon(_lockPath, size: 16, color: color),
          Expanded(
            child: Text(
              keepWords('$who ${isComment ? '남겼어요' : '올렸어요 · 다른 학생에게는 보이지 않아요'}'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
