import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/event.dart';
import '../event_labels.dart';

const _bigSize = 52.0;

/// 여는 시각까지의 카운트다운, 신청받는 동안의 수량, 신청한 뒤의 결과.
class EventStatePanel extends StatelessWidget {
  const EventStatePanel(this.event, {super.key, required this.now});

  final CampusEvent event;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final CampusEvent(:entry, :resultAt, summary: EventSummary(:times, :canceled, :capacity, :method)) = event;
    final isOk = event.eligibility == Eligibility.ok;
    if (entry == null && !canceled && times.opensAt.isAfter(now)) {
      return StatePanel(
        small: '${shortAt(times.opensAt, now)}에 열려요',
        big: BigCount(leftText(times.opensAt.difference(now))),
        note: '시각은 서버에 맞췄어요.${isOk ? ' 로그인은 확인했으니 그대로 기다리면 돼요.' : ''}',
      );
    }
    if (entry == null && !canceled && times.closesAt.isAfter(now)) {
      return StatePanel(
        small: '${shortAt(times.closesAt, now)}까지 신청받아요',
        big: BigCount(peopleText(capacity)),
        note: resultAt == null
            ? '먼저 누른 순서로 정해요.'
            : '${method == 'LOTTERY' ? '먼저 눌러도 확률은 같아요.' : '마감한 뒤에 정해요.'} ${shortAt(resultAt, now)}까지 알려 드려요.',
      );
    }
    final (:small, :big, :note, :isHot) = entryText(event, now);
    return Semantics(
      liveRegion: true,
      child: StatePanel(
        small: small,
        big: Text(
          keepWords(big),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: isHot ? context.colors.fgBrand : null),
        ),
        note: note,
      ),
    );
  }
}

/// 작은 글, 큰 글, 설명을 위에서 아래로 놓는다.
class StatePanel extends StatelessWidget {
  const StatePanel({super.key, required this.small, required this.big, required this.note});

  final String? small;
  final Widget big;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s4,
        children: [
          if (small case final small?) Text(keepWords(small), style: textTheme.bodyMedium),
          big,
          if (note case final note?) Text(keepWords(note), style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// 남은 시간과 수량. 숫자가 바뀌어도 옆이 흔들리지 않게 폭이 같은 숫자를 쓰고, 길면 폭에 맞춰 줄인다.
class BigCount extends StatelessWidget {
  const BigCount(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(
      text,
      maxLines: 1,
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
        fontSize: _bigSize,
        height: 1.15,
        fontWeight: AppFont.black,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}
