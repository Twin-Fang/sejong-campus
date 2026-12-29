import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../router/locations.dart';
import '../../../auth/presentation/ask_login.dart';
import '../../domain/entities/game.dart';
import '../../game_providers.dart';
import '../game_labels.dart';
import '../widgets/code_sheet.dart';
import '../widgets/game_colors.dart';
import '../widgets/game_figure.dart';
import '../widgets/game_parts.dart';

/// 미니게임 첫 화면. 켜져 있는지 받지 못해도 혼자 하는 게임은 할 수 있어 그대로 보인다.
class GamesPage extends ConsumerWidget {
  const GamesPage({super.key});

  Future<void> _enterCode(BuildContext context, WidgetRef ref) async {
    final repository = ref.read(gameRepositoryProvider);
    final path = await showAppBottomSheet<String>(
      context,
      builder: (_) => CodeSheet(
        title: '방 코드로 들어가기',
        message: '방을 만든 사람의 화면에 코드가 있어요.',
        find: (code) async => roomPath(await repository.findByCode(code)),
      ),
    );
    if (path != null && context.mounted) await context.push(path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resting = ref.watch(restingGamesProvider).value ?? const {};
    final isLoggedIn = ref.watch(sessionTokenProvider) != null;
    return RefetchOnReturn(
      path: gamesPath,
      onReturn: () => ref.invalidate(restingGamesProvider),
      child: BackScaffold(
        title: '미니게임',
        subtitle: '혼자서도, 같이도 할 수 있어요',
        body: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
          children: [
            for (final game in GameType.values)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
                child: _GameTile(game, isResting: resting.contains(game)),
              ),
            GameRow(
              icon: peoplePath,
              label: '같이 하기',
              detail: '방을 만들면 모두에게 같은 결과가 보여요',
              onTap: () => pushAfterLogin(context, ref, createPath()),
            ),
            GameRow(
              icon: linkPath,
              label: '방 코드로 들어가기',
              detail: isLoggedIn ? null : '로그인하면 코드로 들어갈 수 있어요',
              onTap: isLoggedIn ? () => _enterCode(context, ref) : () => context.push(loginLocation()),
            ),
          ],
        ),
      ),
    );
  }
}

/// 게임 하나. 쉬는 게임이면 색을 빼고 누를 수 없다.
class _GameTile extends StatelessWidget {
  const _GameTile(this.game, {required this.isResting});

  final GameType game;
  final bool isResting;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, ink = isResting ? colors.fgNeutral : inkColor;
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.r6);
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: !isResting,
        child: PressScale(
          enabled: !isResting,
          child: Material(
            color: isResting ? colors.bgNeutralWeak : game.tone,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: isResting ? null : () => context.push(soloPath(game)),
              child: Stack(
                children: [
                  Positioned(right: 0, bottom: 0, child: GameFigure(game, isResting: isResting)),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 150, minWidth: double.infinity),
                    child: Padding(
                      // 그림이 차지하는 자리에는 글을 놓지 않는다
                      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, 140, AppSpace.s20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            keepWords(game.label),
                            style: textTheme.titleLarge?.copyWith(
                              fontSize: AppFont.s22,
                              fontWeight: AppFont.extraBold,
                              color: ink,
                            ),
                          ),
                          Text(
                            keepWords(isResting ? '잠시 쉬고 있어요. 다시 열리면 할 수 있어요' : game.about),
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: AppFont.s15,
                              color: ink.withValues(alpha: .72),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
