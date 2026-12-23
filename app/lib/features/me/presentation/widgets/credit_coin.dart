import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';

const _size = 20.0;
const _sheetSize = 72.0;
const _textScaleMost = 1.3; // 머리줄의 높이는 그대로라 글자가 더 커지면 넘친다

/// 머리줄의 남은 크레딧. 로그인하기 전에는 보이지 않고, 누르면 몇 번 더 물을 수 있는지 알려 준다.
class CreditCoin extends ConsumerWidget {
  const CreditCoin({super.key, this.prefix = ''});

  /// 크레딧 앞에 붙는 말. 자리가 넉넉한 화면에서만 쓴다.
  final String prefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider).value;
    final credit = me?.credit;
    if (me == null || credit == null) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: '남은 크레딧 ${commaText(credit)}',
      excludeSemantics: true,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          showAppBottomSheet<void>(
            context,
            builder: (_) => _CreditSheet(me: me, credit: credit),
          );
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
            child: Row(
              spacing: AppSpace.s6,
              children: [
                const _Coin(size: _size),
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: _textScaleMost,
                  child: Text(
                    '$prefix${commaText(credit)}',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: context.colors.fgNeutral, fontWeight: AppFont.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CreditSheet extends StatelessWidget {
  const _CreditSheet({required this.me, required this.credit});

  final Me me;
  final int credit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final left = me.remainingToday;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: _Coin(size: _sheetSize)),
          const SizedBox(height: AppSpace.s20),
          Text(
            keepWords('크레딧이 ${commaText(credit)} 남았어요'),
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            keepWords(
              '${left > 0 ? 'AI에게 ${commaText(left)}번 더 물어볼 수 있어요.' : '크레딧이 더 모이면 다시 물어볼 수 있어요.'}\n'
              '하루에 한 번, 처음 들어오면 크레딧을 받아요.',
            ),
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted),
          ),
        ],
      ),
    );
  }
}

/// C를 파낸 채운 동전. 웹의 coin 아이콘(web/components/Icon.tsx)과 같은 모양이다.
class _Coin extends StatelessWidget {
  const _Coin({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _CoinPainter(context.colors.fgBrand));
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final coin = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 11))
      // 파낼 C. 끝이 둥근 띠의 테두리를 한 바퀴 그린다
      ..moveTo(16.17, 7.83)
      ..arcToPoint(const Offset(16.17, 16.17), radius: const Radius.circular(5.9), largeArc: true, clockwise: false)
      ..arcToPoint(const Offset(14.19, 14.19), radius: const Radius.circular(1.4), clockwise: false)
      ..arcToPoint(const Offset(14.19, 9.81), radius: const Radius.circular(3.1), largeArc: true)
      ..arcToPoint(const Offset(16.17, 7.83), radius: const Radius.circular(1.4), clockwise: false)
      ..close();
    canvas.drawPath(coin, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CoinPainter old) => old.color != color;
}
