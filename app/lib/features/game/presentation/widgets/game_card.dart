import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/game.dart';
import '../../domain/game_rules.dart';
import 'game_colors.dart';
import 'game_figure.dart';

const _width = 250.0;

/// 채팅방에 보낸 미니게임. 방이면 들어가는 버튼을, 결과면 몇 번째로 돌린 것인지를 보인다.
/// 메시지 하나로 묶어 읽으므로 들어가는 동작은 메시지에도 둔다.
class GameCard extends StatelessWidget {
  const GameCard(this.shared, {super.key, required this.onEnter});

  final SharedGame shared;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    final (roomId: _, :game, :name, :number, :title, :detail) = shared;
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final small = textTheme.labelSmall?.copyWith(color: colors.fgMuted, height: 1.5);
    return Container(
      width: _width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.bgDefault,
        border: Border.all(color: colors.strokeWeak),
        borderRadius: BorderRadius.circular(AppRadius.r4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (number == null)
            ColoredBox(
              color: game.tone,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpace.s4),
                child: ClipRect(
                  child: SizedBox(
                    height: 92,
                    child: OverflowBox(
                      alignment: Alignment.topCenter,
                      maxHeight: 108,
                      child: GameFigure(game, height: 108),
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s12, AppSpace.s16, AppSpace.s14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(number == null ? '미니게임' : '${game.label} · $number번째 결과', style: small),
                Text(
                  keepWords(number == null ? name : resultLine(game, title, detail)),
                  style: textTheme.titleLarge?.copyWith(fontWeight: AppFont.extraBold),
                ),
                Text(
                  number == null ? '같이 돌려서 정해요' : '서버가 정했어요. 모두 $number번 ${game == GameType.ladder ? '탔어요' : '돌렸어요'}',
                  style: small,
                ),
                if (number == null) ...[
                  const SizedBox(height: AppSpace.s10),
                  ExcludeSemantics(
                    child: AppButton(label: '들어가기', compact: true, onPressed: onEnter),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
