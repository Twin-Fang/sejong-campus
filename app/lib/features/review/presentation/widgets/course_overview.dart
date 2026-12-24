import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../providers/review_data_providers.dart';

// 접었을 때 보이는 줄 수
const _foldedLines = 4;

/// 학교 교과과정에 적힌 과목 개요. 없거나 받지 못하면 아무것도 그리지 않는다.
class CourseOverview extends ConsumerStatefulWidget {
  const CourseOverview({super.key, required this.courseNumber});

  final String courseNumber;

  @override
  ConsumerState<CourseOverview> createState() => _CourseOverviewState();
}

class _CourseOverviewState extends ConsumerState<CourseOverview> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(courseOverviewProvider(widget.courseNumber)).value;
    if (overview == null) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final text = keepWords(overview);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(textTheme.bodyLarge)),
            maxLines: _foldedLines,
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(maxWidth: constraints.maxWidth);
          final long = painter.didExceedMaxLines;
          painter.dispose();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s4,
            children: [
              Semantics(header: true, child: Text('과목 개요', style: textTheme.titleMedium)),
              Text(
                text,
                maxLines: _open ? null : _foldedLines,
                overflow: _open ? null : TextOverflow.ellipsis,
                style: textTheme.bodyLarge,
              ),
              if (long)
                AppLinkButton(label: _open ? '개요 접기' : '개요 더 보기', onPressed: () => setState(() => _open = !_open)),
            ],
          );
        },
      ),
    );
  }
}
