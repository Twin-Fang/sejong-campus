import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/game.dart';
import '../../domain/game_rules.dart';

const _nextPath = 'M9 6l6 6-6 6';

/// 그림과 이름이 있는 누르는 한 줄. [detail]은 [detailLines]줄보다 길면 줄인다.
class GameRow extends StatelessWidget {
  const GameRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.detail,
    this.detailLines = 1,
    this.side = AppSpace.s20,
  });

  final String icon;
  final String label;
  final String? detail;
  final int detailLines;
  final VoidCallback? onTap;

  /// 옆 여백. 이미 여백이 있는 창에서는 0이다.
  final double side;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: side, vertical: AppSpace.s8),
              child: Row(
                spacing: AppSpace.s14,
                children: [
                  LineIcon(icon),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(keepWords(label), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                        if (detail case final detail?)
                          Text(
                            detail,
                            maxLines: detailLines,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium,
                          ),
                      ],
                    ),
                  ),
                  LineIcon(_nextPath, size: AppSpace.s20, color: context.colors.fgSubtle),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 곁의 안내. [isBad]면 고쳐야 한다고 알린다.
class GameHint extends StatelessWidget {
  const GameHint(this.text, {super.key, this.isBad = false, this.center = false});

  /// 금액을 걸 수 없다는 안내. 적은 글([texts])에 금액이 있으면 고쳐 달라고 한다.
  GameHint.money(List<String> texts, {super.key})
    : text = texts.any(isMoney) ? moneyFound : moneyNote,
      isBad = texts.any(isMoney),
      center = false;

  final String text;
  final bool isBad;
  final bool center;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: isBad,
    child: Text(
      keepWords(text),
      textAlign: center ? TextAlign.center : null,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: isBad ? context.colors.fgCritical : null),
    ),
  );
}

/// 나온 결과. [number]는 같이 하는 방에서 몇 번째로 돌린 것인지다. 화면 낭독기는 나오자마자 읽는다.
class ResultView extends StatelessWidget {
  const ResultView({super.key, required this.game, required this.result, this.number});

  final GameType game;
  final GameResult? result;
  final int? number;

  @override
  Widget build(BuildContext context) {
    final result = this.result, textTheme = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 92),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s14, AppSpace.s20, AppSpace.s4),
        child: result == null
            ? null
            : Semantics(
                container: true,
                liveRegion: true,
                label: _spoken(result),
                excludeSemantics: true,
                child: Column(
                  children: [
                    if (number case final number? when number > 1)
                      _NumberTag(number)
                    else
                      Text(_lead, style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15)),
                    Text(
                      keepWords(_headline(result)),
                      textAlign: TextAlign.center,
                      style: textTheme.headlineMedium?.copyWith(fontSize: 30),
                    ),
                    if (game == GameType.lunch)
                      Text(result.detail, style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15)),
                  ],
                ),
              ),
      ),
    );
  }

  String get _lead => game == GameType.lunch ? '오늘은 이거 어때요?' : '결과가 나왔어요';

  String _headline(GameResult result) => game == GameType.ladder ? '${result.title}, ${result.detail}' : result.title;

  /// 사다리는 눈으로만 볼 수 있어 모두의 결과를 읽는다.
  String _spoken(GameResult result) => [
    number == null || number == 1 ? _lead : '$number번째 결과',
    _headline(result),
    if (game == GameType.lunch) result.detail,
    if (result is LadderResult)
      [for (final (i, name) in result.names.indexed) '$name: ${result.outcomeOf(i)}'].join(', '),
  ].join('\n');
}

class _NumberTag extends StatelessWidget {
  const _NumberTag(this.number);

  final int number;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s4),
    decoration: ShapeDecoration(color: context.colors.fgNeutral, shape: const StadiumBorder()),
    child: Text(
      '$number번째 결과',
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: context.colors.bgDefault, fontWeight: AppFont.bold),
    ),
  );
}

/// 스크롤하는 내용과 아래에 붙은 버튼.
class GameLayout extends StatelessWidget {
  const GameLayout({super.key, required this.children, required this.footer});

  final List<Widget> children;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s10, AppSpace.s20, AppSpace.s14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: footer),
      ),
    ],
  );
}

/// 방의 맨 위에 붙는 한 줄 안내.
class RoomStrip extends StatelessWidget {
  const RoomStrip({super.key, required this.icon, required this.text, this.isLive = true});

  final String icon;
  final String text;

  /// 남은 시간처럼 계속 바뀌는 글이면 거짓이고, 바뀔 때마다 읽지 않는다.
  final bool isLive;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: isLive,
    child: Container(
      margin: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s14),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s10),
      decoration: BoxDecoration(color: context.colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
      child: Row(
        spacing: AppSpace.s8,
        children: [
          LineIcon(icon, size: 20),
          Expanded(
            child: Text(
              keepWords(text),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.fgNeutral),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 구역의 제목.
class RoomHeading extends StatelessWidget {
  const RoomHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, AppSpace.s8),
    child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
  );
}

/// 방에 있는 사람 하나. 나는 크림슨이다. [detail]은 이름이 같은 사람을 구분하는 학과다.
class PlayerTag extends StatelessWidget {
  const PlayerTag({super.key, required this.name, required this.isHost, required this.isMe, this.detail});

  final String name;
  final bool isHost;
  final bool isMe;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: [name, ?detail, if (isHost) '방장', if (isMe) '나'].join(', '),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: 7),
        decoration: ShapeDecoration(
          color: isMe ? colors.bgBrandWeak : colors.bgNeutralWeak,
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s6,
          children: [
            Text(
              name,
              style: textTheme.bodyLarge?.copyWith(
                fontSize: AppFont.s15,
                color: isMe ? colors.fgBrand : colors.fgNeutral,
              ),
            ),
            if (detail case final detail?)
              Flexible(
                child: Text(detail, style: textTheme.labelSmall?.copyWith(color: colors.fgMuted)),
              ),
            if (isHost) Text('방장', style: textTheme.labelSmall?.copyWith(color: colors.fgMuted)),
          ],
        ),
      ),
    );
  }
}
