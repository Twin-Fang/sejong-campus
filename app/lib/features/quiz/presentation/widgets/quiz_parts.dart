import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../domain/entities/quiz.dart';
import '../quiz_labels.dart';

const _tick = Duration(milliseconds: 100);
const _hurry = Duration(seconds: 5);

/// 그때까지 남은 시간을 다시 그린다. [now]는 서버의 지금 시각이다.
class Countdown extends StatefulWidget {
  const Countdown({super.key, required this.until, required this.now, required this.builder});

  final DateTime until;
  final DateTime Function() now;
  final Widget Function(BuildContext context, Duration left) builder;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  late final Timer _timer = Timer.periodic(_tick, (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.until.difference(widget.now());
    return widget.builder(context, left.isNegative ? Duration.zero : left);
  }
}

/// 푸는 시간의 막대와 남은 초. 5초가 남으면 크림슨이다.
class QuizTimer extends StatelessWidget {
  const QuizTimer({super.key, required this.seconds, required this.until, required this.now});

  final int seconds;
  final DateTime until;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) => Countdown(
    until: until,
    now: now,
    builder: (context, left) {
      final colors = context.colors, color = left <= _hurry ? colors.fgBrand : colors.fgNeutral;
      return Semantics(
        label: '${secondsLeft(left)}초 남았어요',
        excludeSemantics: true,
        child: Row(
          spacing: AppSpace.s14,
          children: [
            Expanded(
              child: QuizBar(value: left.inMilliseconds / seconds / 1000, color: color),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 28),
              child: Text(
                '${secondsLeft(left)}',
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: AppFont.s22, color: color),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// 채운 만큼을 보이는 가는 막대.
class QuizBar extends StatelessWidget {
  const QuizBar({super.key, required this.value, required this.color, this.height = 6});

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height / 2),
    child: ColoredBox(
      color: context.colors.bgNeutralWeak,
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: value.clamp(0, 1).toDouble(),
        child: SizedBox(
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height / 2)),
          ),
        ),
      ),
    ),
  );
}

/// O나 X의 그림.
class OxMark extends StatelessWidget {
  const OxMark(this.answer, {super.key, required this.size, this.color});

  final String answer;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => LineIcon(
    answer == 'O' ? 'M12 2.9a9.1 9.1 0 1 0 0 18.2a9.1 9.1 0 1 0 0-18.2' : 'M4.3 4.3 19.7 19.7M19.7 4.3 4.3 19.7',
    size: size,
    color: color,
    strokeWidth: 2.9,
  );
}

/// 이름표와 그 옆의 작은 안내.
class QuizLabel extends StatelessWidget {
  const QuizLabel(this.text, {super.key, this.note = ''});

  final String text;
  final String note;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s8),
      child: Text.rich(
        TextSpan(
          text: text,
          style: style?.copyWith(fontWeight: AppFont.semibold),
          children: [if (note.isNotEmpty) TextSpan(text: '  ${keepWords(note)}', style: style)],
        ),
      ),
    );
  }
}

class QuizExplanation extends StatelessWidget {
  const QuizExplanation(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: AppSpace.s14),
      padding: const EdgeInsets.only(left: AppSpace.s14),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: context.colors.strokeWeak, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('해설', style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold)),
          Text(
            keepWords(text),
            style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15, color: context.colors.fgNeutral),
          ),
        ],
      ),
    );
  }
}

String _score(QuizRank rank) => rank.correctCount == 0 ? '0개' : '${rank.correctCount}개 · ${secondsText(rank.millis)}';

/// 이름. 실명이 같은 사람은 학과와 학번을 작게 붙인다.
TextSpan _nameSpan(BuildContext context, QuizRank rank) => TextSpan(
  text: rank.name,
  children: [
    if (rank.detail case final detail?)
      TextSpan(
        text: ' ${keepWords(detail)}',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: rank.isMe ? context.colors.fgBrand : null),
      ),
  ],
);

/// 순위 목록. [showsChange]면 앞 문제에서 몇 계단 오르내렸는지도 보인다.
class QuizRanks extends StatelessWidget {
  const QuizRanks(this.ranks, {super.key, this.showsChange = false});

  final List<QuizRank> ranks;
  final bool showsChange;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, rank) in ranks.indexed) ...[if (index > 0) const Divider(), _row(context, rank)],
    ],
  );

  Widget _row(BuildContext context, QuizRank rank) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final color = rank.isMe ? colors.fgBrand : colors.fgNeutral;
    final steps = rank.change.abs();
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Row(
          spacing: AppSpace.s10,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 32),
              child: Text(
                '${rank.rank}',
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(fontSize: AppFont.s22, color: color),
              ),
            ),
            Expanded(
              child: Text.rich(
                _nameSpan(context, rank),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold, color: color),
              ),
            ),
            if (showsChange && steps > 0)
              Text(
                '${rank.change > 0 ? '▲' : '▼'}$steps',
                semanticsLabel: '$steps계단 ${rank.change > 0 ? '올랐어요' : '내려갔어요'}',
                style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold),
              ),
            Text(_score(rank), style: textTheme.bodyMedium?.copyWith(color: rank.isMe ? colors.fgBrand : null)),
          ],
        ),
      ),
    );
  }
}

/// 3위까지. 1위를 가운데 높이 둔다.
class QuizPodium extends StatelessWidget {
  const QuizPodium(this.ranks, {super.key});

  final List<QuizRank> ranks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (place, flex, height) in const [(1, 10, 44.0), (0, 12, 76.0), (2, 10, 24.0)])
          Expanded(
            flex: flex,
            child: place < ranks.length ? _place(context, ranks[place], place == 0, height) : const SizedBox.shrink(),
          ),
      ],
    ),
  );

  Widget _place(BuildContext context, QuizRank rank, bool isFirst, double height) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
      child: Column(
        children: [
          MergeSemantics(
            child: Column(
              children: [
                Text(
                  '${rank.rank}',
                  semanticsLabel: '${rank.rank}위',
                  style: textTheme.headlineMedium?.copyWith(
                    fontSize: isFirst ? 76 : 44,
                    height: 1.1,
                    color: isFirst ? colors.fgBrand : null,
                  ),
                ),
                Text(
                  keepWords(rank.name),
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(fontWeight: AppFont.extraBold),
                ),
                // 칸이 좁아 이어 쓰면 학과가 낱말 가운데서 끊긴다. 학과와 학번을 한 줄씩 놓고 긴 학과는 줄인다
                for (final part in rank.detail?.split(' ') ?? const <String>[])
                  Text(
                    part,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: AppFont.s12,
                      height: 1.4,
                      color: rank.isMe ? colors.fgBrand : colors.fgMuted,
                    ),
                  ),
                Text(keepWords(_score(rank)), textAlign: TextAlign.center, style: textTheme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s12),
          Container(
            height: height,
            decoration: BoxDecoration(
              color: isFirst ? colors.bgBrandWeak : colors.bgNeutralWeak,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.r3)),
            ),
          ),
        ],
      ),
    );
  }
}

/// 지난 결과에서 내 순위.
class QuizMyRank extends StatelessWidget {
  const QuizMyRank({super.key, required this.mine, required this.playerCount, this.name});

  final QuizRank mine;
  final int playerCount;

  /// 방에서 쓴 이름을 위에 적을 때만 준다.
  final String? name;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final small = textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpace.s10, bottom: AppSpace.s14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (name != null) Text('$name 님은', textAlign: TextAlign.center, style: small),
            Text(
              '${mine.rank}위',
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(fontSize: 52, height: 1.2, color: context.colors.fgBrand),
            ),
            Text('$playerCount명 가운데 ${mine.correctCount}문제를 맞혔어요', textAlign: TextAlign.center, style: small),
          ],
        ),
      ),
    );
  }
}

/// 가운데에 그림과 글, 할 일 하나.
class QuizGone extends StatelessWidget {
  const QuizGone({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String icon;
  final String title;
  final Widget message;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s32),
        child: Column(
          children: [
            Container(
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.bgBrandWeak,
                borderRadius: BorderRadius.circular(AppRadius.composer),
              ),
              child: LineIcon(icon, size: 40, color: colors.fgBrand),
            ),
            const SizedBox(height: AppSpace.s16),
            Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.headlineMedium),
            const SizedBox(height: AppSpace.s6),
            DefaultTextStyle(
              style: textTheme.bodyMedium!.copyWith(fontSize: AppFont.s16),
              textAlign: TextAlign.center,
              child: message,
            ),
            const SizedBox(height: AppSpace.s24),
            AppButton(label: actionLabel, compact: true, onPressed: onAction),
          ],
        ),
      ),
    );
  }
}

/// 받아 온 것을 보인다. 없거나 볼 수 없는 것이면 [missing]을, 받지 못했으면 다시 시도하기를 보인다.
class QuizLoaded<T> extends StatelessWidget {
  const QuizLoaded({
    super.key,
    required this.value,
    required this.missing,
    required this.failed,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> value;
  final String missing;
  final String failed;
  final VoidCallback onRetry;
  final Widget Function(T value) builder;

  @override
  Widget build(BuildContext context) {
    final error = value.error;
    if (value.value case final found? when !value.isReloading) return builder(found);
    if (error == null || value.isLoading) return const SkeletonForm();
    return error is AppException && const {400, 404}.contains(error.statusCode)
        ? MessageView(scene: SolidScene.lost, title: missing, message: error.message)
        : MessageView.error(error, title: failed, onRetry: onRetry);
  }
}
