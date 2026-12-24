import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';

const _markSize = 24.0;

/// 심부름에 지원한 학생들. 글쓴이가 한 명을 고른다.
class ApplicantList extends StatelessWidget {
  const ApplicantList({super.key, required this.applicants, required this.pickedId, required this.onPick});

  final List<MarketParticipant> applicants;
  final String? pickedId;

  /// 더 고를 수 없으면 null이다.
  final ValueChanged<String>? onPick;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onPick = this.onPick;
    return Column(
      children: [
        for (final (index, one) in applicants.indexed) ...[
          if (index > 0) const Divider(),
          MergeSemantics(
            child: Semantics(
              inMutuallyExclusiveGroup: true,
              checked: one.id == pickedId,
              child: InkWell(
                onTap: onPick == null
                    ? null
                    : () {
                        AppHaptics.select();
                        onPick(one.id);
                      },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
                  child: Row(
                    spacing: AppSpace.s14,
                    children: [
                      AvatarImage(one.avatar, size: 48),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(one.name, style: textTheme.bodyLarge),
                            Text(agoWith(one.joinedAt, '지원했어요'), style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                      _Mark(picked: one.id == pickedId),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.picked});

  final bool picked;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.of(context, AppMotion.fast),
    width: _markSize,
    height: _markSize,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: picked ? context.colors.fgBrand : context.colors.fgSubtle, width: picked ? 7 : 1.5),
    ),
  );
}
