import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../domain/entities/feed_post.dart';
import '../feed_labels.dart';
import '../feed_tone.dart';
import '../providers/feed_data_providers.dart';

/// 누구에게 보일지 고르는 창. 고르지 않고 닫으면 null이다.
Future<FeedAudience?> pickAudience(BuildContext context, WidgetRef ref, FeedAudience selected) {
  final friends = ref.read(friendCountProvider).value;
  return showChoiceSheet(
    context,
    title: '누구에게 보여 줄까요?',
    selected: selected,
    choices: [
      for (final audience in FeedAudience.values)
        (value: audience, label: audience.label, detail: audience.detail(friends)),
    ],
  );
}

/// 올리는 화면의 동그란 단추. 사진이나 어두운 바탕 위에 둔다.
class UploadRoundButton extends StatelessWidget {
  const UploadRoundButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.background = const Color(0x99202428),
    this.color = AppColors.onSolid,
    this.iconSize = 22,
  });

  final String label;
  final String icon;
  final VoidCallback? onTap;
  final Color background;
  final Color color;
  final double iconSize;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    style: IconButton.styleFrom(
      fixedSize: const Size.square(44),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: background,
      disabledBackgroundColor: background.withValues(alpha: .5),
    ),
    icon: LineIcon(icon, size: iconSize, color: color),
  );
}

/// 아이콘, 이름, 오른쪽의 값과 화살표가 있는 한 줄.
class UploadRow extends StatelessWidget {
  const UploadRow({super.key, required this.icon, required this.title, required this.onTap, this.value, this.about});

  final String icon;
  final String title;
  final String? value;
  final String? about;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                LineIcon(icon, color: FeedTone.ink),
                const SizedBox(width: 11.5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: FeedText.s16),
                      if (about case final about?) Text(about, style: FeedText.s12),
                    ],
                  ),
                ),
                if (value case final value?)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(value, style: FeedText.s14.tint(FeedTone.sub)),
                  ),
                const LineIcon(FeedGlyph.next, size: 18, color: FeedTone.sub),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
