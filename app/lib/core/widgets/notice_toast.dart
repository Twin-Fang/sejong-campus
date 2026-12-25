import 'dart:async';

import 'package:flutter/material.dart';

import '../keep_words.dart';
import '../theme/app_colors.dart';
import '../theme/app_font.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_space.dart';
import 'app_svg.dart';

const _longMessage = 30;
const _moveIcon = 18.0;
const _moveTextScaleMost = 1.3; // 머리줄의 높이는 그대로라 글자가 더 커지면 넘친다

/// 알림의 종류. 바탕색과 아이콘이 달라진다.
enum NoticeKind { done, undone, error, info }

/// 화면 위에서 잠깐 내려오는 알림. 새 알림이 앞의 것을 밀어낸다. 버튼이 있으면 누를 틈을 주려고 더 오래 머문다.
void showNotice(
  BuildContext context,
  String message, {
  NoticeKind kind = NoticeKind.done,
  String? actionLabel,
  VoidCallback? onAction,
}) => context.findAncestorStateOfType<_NoticeHostState>()!._show((
  message: message,
  kind: kind,
  actionLabel: actionLabel,
  onAction: onAction,
  move: null,
));

/// 서비스를 드나들 때의 작은 알약. 화면이 바뀐 뒤 뜨고, 떠 있는 동안에도 뒤의 버튼이 눌린다.
/// 머리줄 가운데에 뜨고, [isReturn]이면 돌아왔다고 적는다.
void showMoveNotice(BuildContext context, {required String name, required String icon, bool isReturn = false}) =>
    context.findAncestorStateOfType<_NoticeHostState>()!._show((
      message: '${_withDirection(name)} ${isReturn ? '돌아왔어요' : '이동했어요'}',
      kind: NoticeKind.done,
      actionLabel: null,
      onAction: null,
      move: (name: name, icon: icon),
    ));

/// 받침이 있으면 '으로', 없거나 ㄹ이면 '로'를 붙인다.
String _withDirection(String name) {
  final last = (name.runes.last - 0xAC00) % 28;
  return '$name${last == 0 || last == 8 ? '로' : '으로'}';
}

/// 하려던 일이 되지 않았을 때의 알림.
void showErrorNotice(BuildContext context, String message) => showNotice(context, message, kind: NoticeKind.error);

typedef _Notice = ({String message, NoticeKind kind, String? actionLabel, VoidCallback? onAction, _Move? move});

typedef _Move = ({String name, String icon});

/// 알림이 뜨는 자리. 화면을 옮겨도 알림이 남고 시트와 창에 가려지지 않게 Navigator 바깥에 한 번만 둔다.
class NoticeHost extends StatefulWidget {
  const NoticeHost({super.key, required this.child});

  final Widget child;

  @override
  State<NoticeHost> createState() => _NoticeHostState();
}

class _NoticeHostState extends State<NoticeHost> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status.isDismissed) setState(() => _notice = null);
    });
  late final _curve = CurvedAnimation(parent: _controller, curve: AppMotion.bounce, reverseCurve: AppMotion.standard);
  late final _slide = _curve.drive(Tween(begin: const Offset(0, -1.5), end: Offset.zero));

  _Notice? _notice;
  Timer? _timer;

  void _show(_Notice notice) {
    if (notice.move == null) return _drop(notice);
    // 떠 있거나 기다리던 앞의 알림을 치우고 마지막 것만 띄운다
    if (_notice != null) _hide();
    _timer?.cancel();
    _timer = Timer(AppMotion.of(context, AppMotion.fast), () => _drop(notice));
  }

  void _drop(_Notice notice) {
    _timer?.cancel();
    _controller
      ..duration = AppMotion.of(context, AppMotion.normal)
      ..reverseDuration = AppMotion.of(context, AppMotion.fast)
      ..forward(from: 0);
    // 떠 있는 알림을 처음으로 되감을 때도 치우는 일이 불려서, 되감은 뒤에 새 알림을 넣는다
    setState(() => _notice = notice);
    final stay = notice.actionLabel != null
        ? AppMotion.noticeWithAction
        // 까닭과 할 일을 함께 적은 두 문장짜리를 읽을 틈을 준다
        : notice.message.length > _longMessage
        ? AppMotion.longNotice
        : AppMotion.notice;
    _timer = Timer(stay, _hide);
  }

  void _hide() {
    _timer?.cancel();
    _controller.reverse();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notice = _notice;
    return Stack(
      children: [
        widget.child,
        if (notice?.move case final move?)
          _movePill(notice!.message, move)
        else if (notice != null)
          Positioned(
            top: MediaQuery.paddingOf(context).top + AppSpace.s4,
            left: AppSpace.s16,
            right: AppSpace.s16,
            child: FadeTransition(
              opacity: _controller,
              child: SlideTransition(
                position: _slide,
                child: GestureDetector(
                  // 뒤로 가기를 가릴 수 있어 위로 밀면 바로 치운다
                  onVerticalDragUpdate: (details) {
                    if (details.delta.dy < 0) _hide();
                  },
                  child: _NoticeToast(notice: notice, progress: _controller, onClose: _hide),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _movePill(String message, _Move move) => Positioned(
    top: MediaQuery.paddingOf(context).top,
    left: AppSpace.s16,
    right: AppSpace.s16,
    height: kToolbarHeight,
    child: IgnorePointer(
      child: Center(
        child: FadeTransition(
          opacity: _controller,
          child: SlideTransition(
            position: _slide,
            child: _MovePill(message: message, move: move),
          ),
        ),
      ),
    ),
  );
}

/// 옮겨 간 서비스의 그림과 색을 준 이름이 든 연한 크림슨 알약. 다른 알림과 헷갈리지 않게 모양을 달리한다.
class _MovePill extends StatelessWidget {
  const _MovePill({required this.message, required this.move});

  final String message;
  final _Move move;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.bgBrandWeak,
          shape: const StadiumBorder(),
          shadows: [BoxShadow(color: colors.shadow, blurRadius: 20, offset: const Offset(0, 4))],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpace.s6,
            children: [
              if (move.icon.endsWith('.svg'))
                AppSvg(move.icon, height: _moveIcon, color: colors.fgBrand)
              else
                // 로고 그림의 흰 바탕이 네모로 비치지 않게 알약의 색을 곱한다
                Image.asset(
                  move.icon,
                  height: _moveIcon,
                  color: colors.bgBrandWeak,
                  colorBlendMode: BlendMode.multiply,
                  excludeFromSemantics: true,
                ),
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: _moveTextScaleMost,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: move.name,
                        style: TextStyle(color: colors.fgBrand),
                      ),
                      TextSpan(text: message.substring(move.name.length)),
                    ],
                  ),
                  maxLines: 1,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: colors.fgNeutral, fontWeight: AppFont.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeToast extends StatelessWidget {
  const _NoticeToast({required this.notice, required this.progress, required this.onClose});

  final _Notice notice;
  final Animation<double> progress;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme.bodyLarge;
    final (background, accent) = switch (notice.kind) {
      NoticeKind.done => (colors.bgPositiveWeak, colors.fgPositive),
      NoticeKind.undone => (colors.bgNeutralWeak, colors.fgSubtle),
      NoticeKind.error => (colors.bgCriticalWeak, colors.fgCritical),
      NoticeKind.info => (colors.bgBrandWeak, colors.fgBrand),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.r4),
          boxShadow: [BoxShadow(color: colors.shadow, blurRadius: 28, offset: const Offset(0, 8))],
        ),
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.r4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s14),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                CustomPaint(size: const Size.square(24), painter: _MarkPainter(notice.kind, accent, progress)),
                Expanded(child: Text(keepWords(notice.message), style: text)),
                if (notice.actionLabel case final label?)
                  TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: colors.bgDefault,
                      foregroundColor: colors.fgNeutral,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r2)),
                    ),
                    onPressed: () {
                      onClose();
                      notice.onAction?.call();
                    },
                    child: Text(label),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 색 동그라미 위에 표시를 그려 나간다. 좌표는 24x24 기준이다.
class _MarkPainter extends CustomPainter {
  _MarkPainter(this.kind, this.color, this.progress) : super(repaint: progress);

  final NoticeKind kind;
  final Color color;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(size.center(Offset.zero), 11, Paint()..color = color);
    final path = switch (kind) {
      NoticeKind.done || NoticeKind.undone =>
        Path()
          ..moveTo(7, 12.5)
          ..lineTo(10.4, 15.9)
          ..lineTo(17, 9),
      NoticeKind.error =>
        Path()
          ..moveTo(12, 6.8)
          ..lineTo(12, 12.8)
          ..moveTo(12, 16.8)
          ..lineTo(12, 16.9),
      NoticeKind.info =>
        Path()
          ..moveTo(8, 15.5)
          ..lineTo(8, 11.5)
          ..arcToPoint(const Offset(16, 11.5), radius: const Radius.circular(4))
          ..lineTo(16, 15.5)
          ..close()
          ..moveTo(11, 18)
          ..lineTo(13, 18),
    };
    final pen = Paint()
      ..color = AppColors.onSolid
      ..style = PaintingStyle.stroke
      ..strokeWidth = kind == NoticeKind.info ? 2 : 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final drawn = const Interval(.4, 1).transform(progress.value);
    for (final line in path.computeMetrics()) {
      canvas.drawPath(line.extractPath(0, line.length * drawn), pen);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.kind != kind || old.color != color;
}
