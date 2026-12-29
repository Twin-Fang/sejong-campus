import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/meet.dart';
import '../meet_labels.dart';

const _timeWidth = 48.0;
const _titleHeight = 48.0;

/// 한 번에 보이는 날짜의 수.
const _daysShown = 7;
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

/// 날짜와 30분 칸의 표. 요일 줄은 위에, 날짜가 많으면 7일씩 넘긴다. CustomScrollView에 넣는다.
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
    this.title,
    this.action,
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

  /// 요일 위에 붙어 있는 제목과 버튼. 제목이 없으면 날짜가 많을 때 보이는 날짜를 적는다.
  final String? title;
  final Widget? action;

  @override
  State<MeetGrid> createState() => _MeetGridState();
}

class _MeetGridState extends State<MeetGrid> {
  final _canvas = GlobalKey(), _dayRow = GlobalKey();
  double _column = 0;
  int _page = 0;
  MeetCell? _from, _to;

  @override
  void initState() {
    super.initState();
    _showPicked();
  }

  @override
  void didUpdateWidget(MeetGrid old) {
    super.didUpdateWidget(old);
    // 만든 사람이 날짜를 줄이면 보던 쪽이 사라진다
    _page = min(_page, _lastPage);
    if (widget.picked != null && widget.picked != old.picked) {
      _showPicked();
      _revealPicked();
    }
  }

  int get _lastPage => (widget.table.dates.length - 1) ~/ _daysShown;

  /// 보이는 첫 날짜가 몇 번째인지.
  int get _first => _page * _daysShown;

  List<String> get _dates => widget.table.dates.skip(_first).take(_daysShown).toList();

  /// 고른 시간이 있는 쪽으로 간다.
  void _showPicked() {
    if (widget.picked case final picked?) _page = widget.table.dates.indexOf(picked.date) ~/ _daysShown;
  }

  Rect _rectOf(MeetCell from, MeetCell to) => Rect.fromLTRB(
    (from.day - _first) * _column,
    from.row * widget.rowHeight,
    (to.day - _first + 1) * _column,
    (to.row + 1) * widget.rowHeight,
  );

  Rect? get _pickedRect {
    final picked = widget.picked;
    if (picked == null || !_dates.contains(picked.date)) return null;
    final day = widget.table.dates.indexOf(picked.date), start = minuteOf(widget.table.startTime);
    return _rectOf(
      (day: day, row: (minuteOf(picked.startTime) - start) ~/ slotMinutes),
      (day: day, row: (minuteOf(picked.endTime) - start) ~/ slotMinutes - 1),
    );
  }

  void _revealPicked() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    if (_pickedRect case final rect?) _reveal(rect, AppMotion.of(context, AppMotion.normal));
  });

  /// 표의 [rect]가 보이게 위아래로 넘긴다. 위에 붙은 요일 줄에 가리지 않게 직접 잰다.
  void _reveal(Rect rect, Duration duration) {
    final page = Scrollable.of(context);
    final viewport = page.context.findRenderObject()! as RenderBox;
    final canvas = _canvas.currentContext!.findRenderObject()! as RenderBox;
    final days = _dayRow.currentContext!.findRenderObject()! as RenderBox;
    final at = canvas.localToGlobal(rect.topLeft, ancestor: viewport) & rect.size;
    _show(page.position, at.top, at.bottom, days.size.height, viewport.size.height, duration);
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

  /// 표를 벗어난 손가락은 끝 칸을 가리킨다.
  MeetCell _cellAt(Offset at) => (
    day: _first + (at.dx ~/ _column).clamp(0, _dates.length - 1),
    row: (at.dy ~/ widget.rowHeight).clamp(0, widget.table.rows.length - 1),
  );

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
      _column = (constraints.crossAxisExtent - AppSpace.s20 * 2 - _timeWidth) / _dates.length;
      return SliverMainAxisGroup(
        slivers: [
          PinnedHeaderSliver(child: _days(context)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, _bodyTop, AppSpace.s20, 0),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [_times(context), _cells(context)]),
            ),
          ),
        ],
      );
    },
  );

  Widget _titleRow() {
    final textTheme = Theme.of(context).textTheme;
    Widget button(int page, String label, String path) {
      final isEnd = page < 0 || page > _lastPage;
      return IconButton(
        tooltip: label,
        onPressed: isEnd ? null : () => setState(() => _page = page),
        icon: LineIcon(path, size: AppSpace.s20, color: isEnd ? context.colors.fgPlaceholder : null),
      );
    }

    return Row(
      children: [
        Expanded(
          child: Text(
            widget.title ?? '${fullDay(_dates.first)} ~ ${fullDay(_dates.last)}',
            style: widget.title == null ? textTheme.bodyMedium : textTheme.titleLarge,
          ),
        ),
        ?widget.action,
        if (_lastPage > 0) ...[
          button(_page - 1, '앞의 날짜 보기', 'M15 5l-7 7 7 7'),
          button(_page + 1, '뒤의 날짜 보기', 'M9 5l7 7-7 7'),
        ],
      ],
    );
  }

  Widget _days(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dates = _dates;
    return Container(
      key: _dayRow,
      color: context.colors.bgDefault,
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s6, AppSpace.s20, 0),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _textScaleMost,
        child: Column(
          children: [
            if (widget.title != null || _lastPage > 0)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _titleHeight),
                child: _titleRow(),
              ),
            Row(
              children: [
                const SizedBox(width: _timeWidth),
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
                            maxLines: 1,
                            softWrap: false,
                            style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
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
    final rows = widget.table.rows, dates = _dates;
    final colors = context.colors;
    final paint = CustomPaint(
      key: _canvas,
      size: Size(_column * dates.length, widget.rowHeight * rows.length),
      painter: _CellsPainter(
        cells: [
          for (final (index, date) in dates.indexed)
            for (final (row, minute) in rows.indexed)
              (
                rect: _rectOf((day: _first + index, row: row), (day: _first + index, row: row)),
                look: widget.lookOf(slotOf(date, minute)),
                time: '${fullDay(date)} ${timeOf(minute)}',
                isHour: row > 0 && minute % 60 == 0,
                cell: (day: _first + index, row: row),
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

/// 칸이 많게는 336개라 위젯 대신 한 번에 그린다. 화면 낭독기에는 칸마다 하나씩 알린다.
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
