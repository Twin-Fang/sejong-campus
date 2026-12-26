import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/event.dart';
import '../event_labels.dart';

const _labelWidth = 56.0;

/// 언제, 어디서 받는지. [full]이면 수량과 대상, 늦으면 어떻게 되는지까지 적는다.
class EventFacts extends StatelessWidget {
  const EventFacts(this.event, {super.key, required this.now, this.full = false});

  final CampusEvent event;
  final DateTime now;
  final bool full;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final summary = event.summary;
    final width = MediaQuery.textScalerOf(context).scale(_labelWidth);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, value) in [
          ('언제', receiveText(summary.times, now)),
          ('어디', summary.place),
          if (full) ...[
            ('수량', '${peopleText(summary.capacity)} · 한 사람에 하나'),
            ('대상', audienceText(event)),
            if (event.lateMinutes case final minutes?) ('안내', '$minutes분 안에 오지 않으면 다음 순번에게 넘어가요'),
          ],
        ])
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  SizedBox(
                    width: width,
                    child: Text(label, style: textTheme.bodyMedium),
                  ),
                  Expanded(child: Text(keepWords(value), style: textTheme.bodyLarge)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
