import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/feed_post.dart';
import '../feed_labels.dart';
import '../providers/feed_data_providers.dart';

/// "모두"와 "친구에게만" 두 줄.
class AudiencePicker extends ConsumerWidget {
  const AudiencePicker({super.key, required this.selected, required this.onSelect});

  final FeedAudience selected;
  final ValueChanged<FeedAudience> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final friends = ref.watch(friendCountProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final audience in FeedAudience.values) ...[
          MergeSemantics(
            child: Semantics(
              button: true,
              selected: audience == selected,
              child: InkWell(
                onTap: () {
                  AppHaptics.select();
                  onSelect(audience);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                  child: Row(
                    spacing: AppSpace.s14,
                    children: [
                      LineIcon(audience.icon),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(audience.label, style: textTheme.bodyLarge),
                            Text(
                              keepWords(audience.detail(friends)),
                              style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle),
                            ),
                          ],
                        ),
                      ),
                      if (audience == selected) LineIcon(checkPath, color: colors.fgBrand, strokeWidth: 2.6),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Divider(),
        ],
      ],
    );
  }
}
