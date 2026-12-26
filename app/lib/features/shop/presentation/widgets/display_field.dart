import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../community/domain/entities/post.dart' show AuthorDisplay;
import '../../../community/presentation/community_labels.dart';
import '../../../market/presentation/widgets/form_fields.dart' show LabeledField;

const _downPath = 'm6 9 6 6 6-6';

/// 누르면 이름 표시를 고르는 칸. 다른 학생에게 보일 이름이 함께 있다.
class DisplayField extends StatelessWidget {
  const DisplayField({super.key, required this.display, required this.me, required this.onTap});

  final AuthorDisplay display;
  final Me me;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: LabeledField(
        label: '이름 표시',
        child: Semantics(
          button: true,
          child: Material(
            color: context.colors.bgNeutralWeak,
            borderRadius: BorderRadius.circular(AppRadius.r3),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(display.label, style: textTheme.titleLarge),
                          Text(display.nameOf(me), style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                    LineIcon(_downPath, size: 20, color: context.colors.fgSubtle),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
