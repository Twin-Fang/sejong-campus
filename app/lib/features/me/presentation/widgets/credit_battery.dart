import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';

const _full = 100; // 배터리가 가득 차 보이는 크레딧
const _size = Size(30, 16);
const _sheetSize = Size(96, 50);
const _textScaleMost = 1.3; // 머리줄의 높이는 그대로라 글자가 더 커지면 넘친다

/// 머리줄의 남은 크레딧을 물을 수 있는 횟수로 보여 준다. 로그인하기 전에는 보이지 않고, 누르면 자세히 알려 준다.
class CreditBattery extends ConsumerWidget {
  const CreditBattery({super.key, this.prefix = ''});

  /// 횟수 앞에 붙는 말. 자리가 넉넉한 화면에서만 쓴다.
  final String prefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider).value;
    final credit = me?.credit;
    if (me == null || credit == null) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: '남은 크레딧 ${commaText(credit)}, 질문 ${commaText(me.remainingToday)}번',
      excludeSemantics: true,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          AppHaptics.select();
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
                _Battery(size: _size, level: _levelOf(me, credit)),
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: _textScaleMost,
                  child: Text(
                    '$prefix${commaText(me.remainingToday)}번',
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

/// 한 번도 물을 수 없으면 조금 남았어도 비어 보인다.
double _levelOf(Me me, int credit) => me.remainingToday == 0 ? 0 : math.min(1, credit / _full);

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
          Center(
            child: _Battery(size: _sheetSize, level: _levelOf(me, credit)),
          ),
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

/// 남은 만큼 물이 찬 배터리. 나타날 때와 양이 바뀔 때 출렁이다 멎는다.
class _Battery extends StatefulWidget {
  const _Battery({required this.size, required this.level});

  final Size size;
  final double level;

  @override
  State<_Battery> createState() => _BatteryState();
}

class _BatteryState extends State<_Battery> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: AppMotion.slosh);
  double _from = 0;

  double get _level => _from + (widget.level - _from) * AppMotion.enter.transform(_time.value);

  void _pour() => MediaQuery.disableAnimationsOf(context) ? _time.value = 1 : _time.forward(from: 0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_time.isDismissed || MediaQuery.disableAnimationsOf(context)) _pour();
  }

  @override
  void didUpdateWidget(_Battery old) {
    super.didUpdateWidget(old);
    if (old.level == widget.level) return;
    _from = old.level;
    _pour();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: _time,
      builder: (_, _) => CustomPaint(
        size: widget.size,
        painter: _BatteryPainter(_level, _time.value, shell: colors.fgNeutral, water: colors.fgBrand),
      ),
    );
  }
}

class _BatteryPainter extends CustomPainter {
  const _BatteryPainter(this.level, this.time, {required this.shell, required this.water});

  final double level;
  final double time;
  final Color shell;
  final Color water;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height / 16;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 * unit
      ..strokeCap = StrokeCap.round
      ..color = shell;
    final body = Rect.fromLTRB(unit, unit, size.width - 4 * unit, size.height - unit);
    canvas
      ..drawRRect(RRect.fromRectAndRadius(body, Radius.circular(4.5 * unit)), line)
      ..drawLine(Offset(size.width - unit, size.height * .36), Offset(size.width - unit, size.height * .64), line);
    if (level <= 0) return;

    final tank = body.deflate(2.2 * unit);
    // 배터리처럼 왼쪽부터 차고, 물의 오른쪽 면이 물결친다
    final edge = tank.left + tank.width * level;
    final swell = 2.4 * unit * (1 - time);
    double surface(double y) => edge + math.sin(y / tank.height * math.pi * 1.6 + time * math.pi * 7) * swell;
    final wave = Path()..moveTo(tank.left, tank.top);
    for (var step = 0; step <= 12; step++) {
      final y = step / 12;
      wave.lineTo(surface(y * tank.height), tank.top + y * tank.height);
    }
    wave
      ..lineTo(tank.left, tank.bottom)
      ..close();
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(tank, Radius.circular(2.4 * unit)))
      ..drawPath(wave, Paint()..color = water)
      ..restore();
  }

  @override
  bool shouldRepaint(_BatteryPainter old) =>
      old.level != level || old.time != time || old.shell != shell || old.water != water;
}
