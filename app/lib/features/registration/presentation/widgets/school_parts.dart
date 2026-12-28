import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'school_colors.dart';

// 앱의 글자 모양이 섞이지 않게 이 화면의 글자는 모두 여기에서 시작한다.
// keepWords로 감싼 글은 letterSpacing을 0으로 둔다. 음수면 사이에 넣은 글자까지 좁혀져 줄 끝이 잘린다
const schoolText = TextStyle(
  inherit: false,
  fontSize: 13,
  height: 1.2,
  letterSpacing: -0.2,
  color: SchoolColors.text,
  textBaseline: TextBaseline.alphabetic,
  leadingDistribution: TextLeadingDistribution.even,
);

/// 폭이 좁은 휴대폰에서는 버튼과 띠를 줄인다.
bool isNarrow(BuildContext context) => MediaQuery.sizeOf(context).width <= 380;

/// 학교 화면의 그림. 16칸 바탕에 선으로 그린다.
enum SchoolIcon {
  star('<path d="M8 1.6l1.9 4.2 4.5.5-3.4 3 1 4.5L8 11.5l-4 2.3 1-4.5-3.4-3 4.5-.5z"/>', 1.5),
  search('<circle cx="6.6" cy="6.6" r="4.4"/><path d="M10 10l4.4 4.4"/>', 2.4),
  close('<path d="M2 2l12 12M14 2L2 14"/>', 1.4),
  toTop('<path d="M2 1.5h12M8 15V5M3.5 9L8 4.5 12.5 9"/>', 1.4),
  check('<path d="M1.6 8l4.8 4.8 8-9.6"/>', 1.6),
  alert('<path d="M8 0.5v9.5M8 12.6v3" />', 2.6);

  const SchoolIcon(this.path, this.strokeWidth);

  final String path;
  final double strokeWidth;

  Widget draw(double size, Color color) => SvgPicture.string(
    '<svg viewBox="0 0 16 16" fill="none" stroke="#000" stroke-width="$strokeWidth">$path</svg>',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}

enum SchoolButtonKind { red, navy, outline, search }

/// 네모난 버튼. 정해진 너비보다 글자가 길면 글자를 줄인다.
class SchoolButton extends StatelessWidget {
  const SchoolButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = SchoolButtonKind.red,
    this.width,
    this.minWidth = 0,
    this.height = 44,
    this.fontSize = 14,
    this.semanticsLabel,
  });

  final String label;

  /// null이면 누를 수 없는 회색 버튼이다.
  final VoidCallback? onPressed;
  final SchoolButtonKind kind;
  final double? width;
  final double minWidth;
  final double height;
  final double fontSize;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final (color, pressed, foreground) = switch (kind) {
      _ when !enabled => (SchoolColors.disabled, SchoolColors.disabled, SchoolColors.disabledText),
      SchoolButtonKind.red => (SchoolColors.red, SchoolColors.redPressed, SchoolColors.background),
      SchoolButtonKind.navy => (SchoolColors.navy, SchoolColors.navyPressed, SchoolColors.background),
      SchoolButtonKind.outline => (SchoolColors.background, SchoolColors.locked, SchoolColors.text),
      SchoolButtonKind.search => (SchoolColors.headNavy, SchoolColors.headNavy, SchoolColors.background),
    };
    final border = !enabled
        ? SchoolColors.disabledLine
        : kind == SchoolButtonKind.outline
        ? SchoolColors.text
        : null;
    final text = Text(
      label,
      semanticsLabel: semanticsLabel,
      maxLines: 1,
      style: schoolText.copyWith(fontSize: fontSize, color: foreground),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            gradient: enabled && kind == SchoolButtonKind.search ? SchoolColors.searchGradient : null,
            border: border == null ? null : Border.all(color: border),
            borderRadius: BorderRadius.circular(2),
          ),
          child: InkWell(
            onTap: onPressed,
            splashFactory: NoSplash.splashFactory,
            highlightColor: pressed,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: minWidth),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: width == null ? 15 : 3),
                child: Center(
                  widthFactor: 1,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: kind == SchoolButtonKind.search
                        ? Row(spacing: 7, children: [SchoolIcon.search.draw(14, foreground), text])
                        : text,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 붉은 막대가 붙은 이름.
class BarLabel extends StatelessWidget {
  const BarLabel(this.label, {super.key, required this.style, this.barHeight = 13});

  final String label;
  final TextStyle style;
  final double barHeight;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      Container(width: 4, height: barHeight, color: SchoolColors.bar),
      Flexible(child: Text(label, style: style)),
    ],
  );
}

/// 꼭 채우는 칸의 왼쪽 위에 붙는 세모.
class RequiredCorner extends StatelessWidget {
  const RequiredCorner({super.key, this.color = SchoolColors.required, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _TrianglePainter(color, const [Offset.zero, Offset(8, 0), Offset(0, 8)]),
    child: child,
  );
}

/// 고르는 칸 오른쪽의 아래 세모.
class DropArrow extends StatelessWidget {
  const DropArrow({super.key});

  @override
  Widget build(BuildContext context) => const CustomPaint(
    size: Size(11, 9),
    painter: _TrianglePainter(SchoolColors.frame, [Offset.zero, Offset(11, 0), Offset(5.5, 9)]),
  );
}

class _TrianglePainter extends CustomPainter {
  const _TrianglePainter(this.color, this.points);

  final Color color;
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(Path()..addPolygon(points, true), Paint()..color = color);

  @override
  bool shouldRepaint(_TrianglePainter old) => old.color != color;
}

/// "데이터 처리중 입니다." 막대.
class ProcessingBox extends StatefulWidget {
  const ProcessingBox({super.key});

  @override
  State<ProcessingBox> createState() => _ProcessingBoxState();
}

class _ProcessingBoxState extends State<ProcessingBox> with SingleTickerProviderStateMixin {
  late final _move = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat();

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: 295,
      constraints: const BoxConstraints(minHeight: 81),
      padding: const EdgeInsets.fromLTRB(13, 21, 13, 12),
      decoration: BoxDecoration(
        color: SchoolColors.processing,
        border: Border.all(color: SchoolColors.processingLine),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          const Text('데이터 처리중 입니다.', style: schoolText),
          Container(
            height: 24,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(3)),
            foregroundDecoration: BoxDecoration(
              border: Border.all(color: SchoolColors.stripeLine),
              borderRadius: BorderRadius.circular(3),
            ),
            child: CustomPaint(painter: _StripePainter(_move)),
          ),
        ],
      ),
    ),
  );
}

class _StripePainter extends CustomPainter {
  _StripePainter(this.move) : super(repaint: move);

  static const _period = 30.0, _band = 15.0;

  final Animation<double> move;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = SchoolColors.stripeLight);
    final dark = Paint()..color = SchoolColors.stripeDark;
    final height = size.height;
    for (var x = (move.value - 1) * _period; x < size.width + height; x += _period) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x + _band, 0),
          Offset(x + _period, 0),
          Offset(x + _period - height, height),
          Offset(x + _band - height, height),
        ], true),
        dark,
      );
    }
  }

  @override
  bool shouldRepaint(_StripePainter old) => false;
}
