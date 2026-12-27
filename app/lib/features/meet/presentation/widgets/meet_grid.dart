import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/meet.dart';
import '../meet_labels.dart';

const _timeWidth = 48.0;
const _minColumn = 46.0;
// 첫 시각의 글자가 칸의 위쪽 선에 걸쳐 놓일 자리
const _bodyTop = 8.0;
const _hatchGap = 7.0;
const _pickedStroke = 2.5;
// 표의 폭이 정해져 있어 글자가 더 커지면 칸을 넘친다
const _textScaleMost = 1.2;

/// 표의 칸. day는 몇 번째 날짜, row는 몇 번째 시각인지다.
typedef MeetCell = ({int day, int row});

/// 칸 하나의 모습. [label]은 화면 낭독기가 때 뒤에 읽는 말이다. [hatch]가 있으면 그 색으로 빗금을 긋는다.
typedef MeetCellLook = ({Color color, Color? hatch, bool selected, String label});

/// 날짜와 30분 칸의 표. 요일 줄은 위에, 시각은 왼쪽에 붙어 있고 날짜가 많으면 옆으로 넘긴다. CustomScrollView에 넣는다.
/// [onDraw]가 있으면 손가락으로 끌어 칠하고, 화면은 시각 열과 요일 줄, 표 바깥을 밀어 움직인다.
class MeetGrid extends StatefulWidget {
  const MeetGrid({
    super.key,
    required this.table,
    required this.rowHeight,
    required this.lookOf,
    required this.onTap,
    this.onDraw,
    this.onDrawEnd,
    this.picked,
  });

  final MeetTable table;
  final double rowHeight;
  final MeetCellLook Function(String slot) lookOf;

  /// 한 칸을 눌렀다. 칠하는 표에서는 화면 낭독기만 부른다.
  final ValueChanged<MeetCell> onTap;

  /// from에서 to까지 끌었다. 끄는 동안 칸이 바뀔 때마다 부른다.
  final void Function(MeetCell from, MeetCell to)? onDraw;
  final VoidCallback? onDrawEnd;

  /// 테두리로 표시할 시간. 바뀌면 보이는 곳으로 옮겨 간다.
  final MeetTime? picked;

  @override
  State<MeetGrid> createState() => _MeetGridState();
}

class _MeetGridState extends State<MeetGrid> {
  final _head = ScrollController(), _body = ScrollController();
  final _canvas = GlobalKey(), _dayRow = GlobalKey();
  double _column = _minColumn;
  MeetCell? _from, _to;

  @override
  void initState() {
    super.initState();
    // 요일 줄과 표는 함께 넘어간다
    _head.addListener(() => _follow(_head, _body));
    _body.addListener(() => _follow(_body, _head));
    if (widget.picked != null) _revealPicked(Duration.zero);
  }

  @override
  void didUpdateWidget(MeetGrid old) {
    super.didUpdateWidget(old);
    if (widget.picked != null && widget.picked != old.picked) _revealPicked(AppMotion.of(context, AppMotion.normal));
  }

  @override
  void dispose() {
    _head.dispose();
    _body.dispose();
    super.dispose();
  }

  void _follow(ScrollController moved, ScrollController other) {
    if (other.hasClients && other.offset != moved.offset) other.jumpTo(moved.offset);
  }

  Rect _rectOf(MeetCell from, MeetCell to) => Rect.fromLTRB(
    from.day * _column,
    from.row * widget.rowHeight,
    (to.day + 1) * _column,
    (to.row + 1) * widget.rowHeight,
  );

  Rect? get _pickedRect {
    final picked = widget.picked;
    if (picked == null) return null;
    final day = widget.table.dates.indexOf(picked.date), start = minuteOf(widget.table.startTime);
    return _rectOf(
      (day: day, row: (minuteOf(picked.startTime) - start) ~/ slotMinutes),
      (day: day, row: (minuteOf(picked.endTime) - start) ~/ slotMinutes - 1),
    );
  }

  void _revealPicked(Duration duration) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    if (_pickedRect case final rect?) _reveal(rect, duration);
  });

  /// 표의 [rect]가 보이게 위아래와 옆으로 넘긴다. 위에 붙은 요일 줄에 가리지 않게 직접 잰다.
  void _reveal(Rect rect, Duration duration) {
    final page = Scrollable.of(context);
    final viewport = page.context.findRenderObject()! as RenderBox;
    final canvas = _canvas.currentContext!.findRenderObject()! as RenderBox;
    final days = _dayRow.currentContext!.findRenderObject()! as RenderBox;
    final at = canvas.localToGlobal(rect.topLeft, ancestor: viewport) & rect.size;
    _show(page.position, at.top, at.bottom, days.size.height, viewport.size.height, duration);
    _show(
      _body.position,
      rect.left - _body.offset,
      rect.right - _body.offset,
      0,
      _body.position.viewportDimension,
      duration,
    );
  }

  /// [start]에서 [end]까지가 [from]과 [to] 사이에 들어오는 만큼만 넘긴다. 다 들어가지 않으면 앞을 보인다.
  void _show(ScrollPosition position, double start, double end, double from, double to, Duration duration) {
    final by = start < from || end - start > to - from
        ? start - from
        : end > to
        ? end - to
        : 0.0;
    if (by == 0) return;
    final target = (position.pixels + by).clamp(position.minScrollExtent, position.maxScrollExtent);
    if (duration == Duration.zero) return position.jumpTo(target);
    position.animateTo(target, duration: duration, curve: AppMotion.standard);
  }

  /// 표를 벗어난 손가락은 보이는 끝 칸을 가리킨다.
  MeetCell _cellAt(Offset at) {
    final left = _body.offset, right = left + _body.position.viewportDimension - 1;
    return (
      day: (at.dx.clamp(left, right) ~/ _column).clamp(0, widget.table.dates.length - 1),
      row: (at.dy ~/ widget.rowHeight).clamp(0, widget.table.rows.length - 1),
    );
  }

  void _drawTo(Offset at) {
    final cell = _cellAt(at);
    if (cell == _to) return;
    AppHaptics.select();
    _to = cell;
    widget.onDraw!(_from ??= cell, cell);
  }

  void _endDraw() {
    _from = _to = null;
    widget.onDrawEnd?.call();
  }

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final days = widget.table.dates.length;
      final room = constraints.crossAxisExtent - AppSpace.s20 * 2 - _timeWidth;
      // 한 번에 다 들어가지 않으면 마지막 칸이 반만 보이게 해서 옆으로 더 있다는 것을 알린다
      _column = room / days >= _minColumn
          ? room / days
          : (room + AppSpace.s20) / (((room + AppSpace.s20) / _minColumn - .5).floor() + .5);
      return SliverMainAxisGroup(
        slivers: [
          PinnedHeaderSliver(child: _days(context)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpace.s20, top: _bodyTop),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _times(context),
                  Expanded(child: _sideways(_body, _cells(context))),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _sideways(ScrollController controller, Widget child) => SingleChildScrollView(
    controller: controller,
    scrollDirection: Axis.horizontal,
    // 두 줄이 서로를 따라가서 끝에서 튕기면 어긋난다
    physics: const ClampingScrollPhysics(),
    padding: const EdgeInsets.only(right: AppSpace.s20),
    child: child,
  );

  Widget _days(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dates = widget.table.dates;
    return Container(
      key: _dayRow,
      color: context.colors.bgDefault,
      padding: const EdgeInsets.only(left: AppSpace.s20 + _timeWidth, top: AppSpace.s6),
      child: _sideways(
        _head,
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: _textScaleMost,
          child: Row(
            children: [
              for (final (index, date) in dates.indexed)
                Semantics(
                  label: fullDay(date),
                  excludeSemantics: true,
                  child: SizedBox(
                    width: _column,
                    child: Column(
                      children: [
                        Text(weekdayOf(date), style: textTheme.labelSmall?.copyWith(color: context.colors.fgMuted)),
                        Text(
                          // 달이 바뀌는 날에는 달도 적는다
                          index == 0 || date.substring(0, 7) != dates[index - 1].substring(0, 7)
                              ? '${DateTime.parse(date).month}/${DateTime.parse(date).day}'
                              : '${DateTime.parse(date).day}',
                          style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // 때는 칸마다 읽어 준다
  Widget _times(BuildContext context) {
    final rows = widget.table.rows;
    return ExcludeSemantics(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _textScaleMost,
        child: SizedBox(
          width: _timeWidth,
          height: rows.length * widget.rowHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (index, minute) in rows.indexed)
                if (index == 0 || minute % 60 == 0)
                  Positioned(
                    top: index * widget.rowHeight,
                    right: AppSpace.s8,
                    child: FractionalTranslation(
                      translation: const Offset(0, -.5),
                      child: Text(
                        timeOf(minute),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: AppFont.s12,
                          height: 1.2,
                          color: context.colors.fgSubtle,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cells(BuildContext context) {
    final MeetTable(:dates, :rows) = widget.table;
    final colors = context.colors;
    final paint = CustomPaint(
      key: _canvas,
      size: Size(_column * dates.length, widget.rowHeight * rows.length),
      painter: _CellsPainter(
        cells: [
          for (final (day, date) in dates.indexed)
            for (final (row, minute) in rows.indexed)
              (
                rect: _rectOf((day: day, row: row), (day: day, row: row)),
                look: widget.lookOf(slotOf(date, minute)),
                time: '${fullDay(date)} ${timeOf(minute)}',
                isHour: row > 0 && minute % 60 == 0,
                cell: (day: day, row: row),
              ),
        ],
        picked: _pickedRect,
        gap: colors.bgDefault,
        outline: colors.fgNeutral,
        onTap: widget.onTap,
        onFocus: (rect) => _reveal(rect, AppMotion.of(context, AppMotion.fast)),
      ),
    );
    if (widget.onDraw == null) {
      return GestureDetector(
        excludeFromSemantics: true,
        onTapUp: (details) => widget.onTap(_cellAt(details.localPosition)),
        child: paint,
      );
    }
    return RawGestureDetector(
      excludeFromSemantics: true,
      gestures: {
        _DrawRecognizer: GestureRecognizerFactoryWithHandlers<_DrawRecognizer>(
          _DrawRecognizer.new,
          (recognizer) => recognizer
            ..onMove = _drawTo
            ..onEnd = _endDraw,
        ),
      },
      child: paint,
    );
  }
}

/// 손가락이 닿는 순간 이겨서 화면 스크롤이 끼어들지 못한다. 처음 닿은 손가락만 따라간다.
class _DrawRecognizer extends OneSequenceGestureRecognizer {
  late ValueChanged<Offset> onMove;
  late VoidCallback onEnd;
  int? _pointer;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
    if (_pointer != null) return;
    _pointer = event.pointer;
    onMove(event.localPosition);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer == _pointer) {
      if (event is PointerMoveEvent) onMove(event.localPosition);
      if (event is PointerUpEvent || event is PointerCancelEvent) {
        _pointer = null;
        onEnd();
      }
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'meet draw';
}

typedef _Cell = ({Rect rect, MeetCellLook look, String time, bool isHour, MeetCell cell});

/// 칸이 많게는 672개라 위젯 대신 한 번에 그린다. 화면 낭독기에는 칸마다 하나씩 알린다.
class _CellsPainter extends CustomPainter {
  const _CellsPainter({
    required this.cells,
    required this.picked,
    required this.gap,
    required this.outline,
    required this.onTap,
    required this.onFocus,
  });

  final List<_Cell> cells;
  final Rect? picked;
  final Color gap;
  final Color outline;
  final ValueChanged<MeetCell> onTap;
  final ValueChanged<Rect> onFocus;

  @override
  void paint(Canvas canvas, Size size) {
    final gapPaint = Paint()..color = gap;
    for (final (:rect, :look, :isHour, time: _, cell: _) in cells) {
      final box = Rect.fromLTRB(rect.left + 1, rect.top, rect.right - 1, rect.bottom);
      canvas.drawRect(box, Paint()..color = look.color);
      if (look.hatch case final hatch?) _drawHatch(canvas, box, hatch);
      if (isHour) canvas.drawRect(Rect.fromLTWH(box.left, box.top, box.width, 1), gapPaint);
    }
    if (picked case final picked?) {
      canvas.drawRect(
        picked.deflate(_pickedStroke / 2),
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = _pickedStroke,
      );
    }
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (_) => [
        for (final (:rect, :look, :time, :cell, isHour: _) in cells)
          CustomPainterSemantics(
            key: ValueKey(cell),
            rect: rect,
            properties: SemanticsProperties(
              label: '$time, ${look.label}',
              selected: look.selected,
              button: true,
              textDirection: TextDirection.ltr,
              onTap: () => onTap(cell),
              onDidGainAccessibilityFocus: () => onFocus(rect),
            ),
          ),
      ];

  @override
  bool shouldRepaint(_CellsPainter old) => true;
}

// 선의 자리를 표 전체의 좌표로 정해서, 이어진 수업에서 빗금이 끊기지 않는다
void _drawHatch(Canvas canvas, Rect box, Color color) {
  final paint = Paint()..color = color;
  canvas
    ..save()
    ..clipRect(box);
  final last = box.right + box.bottom;
  for (var sum = ((box.left + box.top) / _hatchGap).floor() * _hatchGap; sum <= last; sum += _hatchGap) {
    canvas.drawLine(Offset(box.left, sum - box.left), Offset(box.right, sum - box.right), paint);
  }
  canvas.restore();
}

/// 표 밖에서 빗금의 뜻을 알려 주는 작은 칸.
class MeetHatchPainter extends CustomPainter {
  const MeetHatchPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => _drawHatch(canvas, Offset.zero & size, color);

  @override
  bool shouldRepaint(MeetHatchPainter old) => old.color != color;
}

/// 사람 수가 많을수록 진한 색.
Color meetHeat(BuildContext context, double share) =>
    Color.lerp(context.colors.bgDefault, context.colors.fgBrand, pow(share, 1.3).toDouble())!;
