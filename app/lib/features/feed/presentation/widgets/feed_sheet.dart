import 'package:flutter/material.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/line_icon.dart';
import '../feed_tone.dart';

/// 피드의 판이 화면에서 차지하는 높이.
const feedSheetPortion = .7;

const _shape = RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(38)));

/// 피드와 스토리에서 아래에서 올라오는 판. 뒤를 어둡게 하고 모서리가 완만하다.
Future<T?> showFeedSheet<T>(BuildContext context, {required WidgetBuilder builder, bool transparent = false}) =>
    showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      barrierColor: FeedTone.veil,
      // 높이를 바꾸는 판은 판의 바탕을 스스로 그린다
      backgroundColor: transparent ? Colors.transparent : null,
      elevation: 0,
      shape: transparent ? null : _shape,
      clipBehavior: transparent ? null : Clip.antiAlias,
      enableDrag: !transparent,
      builder: builder,
    );

/// 끌어서 높이를 바꾸는 판. 가운데와 끝까지 두 자리에 붙고, 아래로 끌면 닫힌다.
/// 손잡이와 [header]를 끌어도 되고, 맨 위까지 올린 목록을 끌어도 된다. [expanded]면 끝까지 펼친다.
class FeedDragSheet extends StatefulWidget {
  const FeedDragSheet({
    super.key,
    required this.header,
    required this.builder,
    required this.expanded,
    this.portion = feedSheetPortion,
  });

  final Widget header;
  final Widget Function(BuildContext context, ScrollController scroll) builder;
  final bool expanded;

  /// 가운데에 섰을 때 화면에서 차지하는 높이.
  final double portion;

  @override
  State<FeedDragSheet> createState() => _FeedDragSheetState();
}

class _FeedDragSheetState extends State<FeedDragSheet> {
  static const _settle = Duration(milliseconds: 300);
  static const _fling = 500.0;

  final _sheet = DraggableScrollableController();

  /// 끌기 시작한 높이. 끝까지 펼친 판을 내리면 닫지 않고 가운데에 먼저 붙는다.
  double _from = 0;

  @override
  void didUpdateWidget(FeedDragSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expanded && !oldWidget.expanded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _moveTo(1));
    }
  }

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  void _moveTo(double size) {
    if (_sheet.isAttached) _sheet.animateTo(size, duration: _settle, curve: Curves.easeOutCubic);
  }

  void _onDragEnd(double velocity, double middle) {
    final size = _sheet.size;
    if (velocity > _fling || velocity < -_fling) {
      return _moveTo(velocity < 0 ? 1 : (_from > middle + .02 ? middle : 0));
    }
    _moveTo(
      size < middle * .7
          ? 0
          : size < (1 + middle) / 2
          ? middle
          : 1,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = box.maxHeight,
          middle = (MediaQuery.sizeOf(context).height * widget.portion / height).clamp(.0, 1.0);
      return DraggableScrollableSheet(
        controller: _sheet,
        expand: false,
        initialChildSize: middle,
        minChildSize: 0,
        snap: true,
        snapSizes: middle < 1 ? [middle] : null,
        snapAnimationDuration: _settle,
        builder: (context, scroll) => LayoutBuilder(
          builder: (context, sheet) => Material(
            color: Colors.white,
            shape: _shape,
            clipBehavior: Clip.antiAlias,
            // 가운데보다 낮아지면 내용을 줄이지 않고 판째 내려가 보이게 한다
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: 0,
              maxHeight: sheet.maxHeight < height * middle ? height * middle : sheet.maxHeight,
              child: Column(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: (_) => _from = _sheet.size,
                    onVerticalDragUpdate: (drag) =>
                        _sheet.jumpTo((_sheet.size - drag.primaryDelta! / height).clamp(0, 1)),
                    onVerticalDragEnd: (drag) => _onDragEnd(drag.primaryVelocity ?? 0, middle),
                    child: Column(children: [const FeedSheetHandle(), widget.header]),
                  ),
                  Expanded(child: widget.builder(context, scroll)),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class FeedSheetHandle extends StatelessWidget {
  const FeedSheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: Container(
      width: 33,
      height: 3,
      margin: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(color: FeedTone.handle, borderRadius: BorderRadius.circular(2)),
    ),
  );
}

typedef FeedMenuItem<T> = ({T value, String label, String icon, bool isWarning});

/// 회색 묶음 안에 아이콘과 이름이 한 줄씩 있는 메뉴. 고르지 않고 닫으면 null이다.
Future<T?> showFeedMenuSheet<T>(BuildContext context, List<FeedMenuItem<T>> items) => showFeedSheet<T>(
  context,
  builder: (context) => SafeArea(
    top: false,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const FeedSheetHandle(),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Material(
              color: FeedTone.fill,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    for (final item in items)
                      Semantics(
                        button: true,
                        child: InkWell(
                          onTap: () {
                            AppHaptics.select();
                            Navigator.pop(context, item.value);
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 52),
                            padding: const EdgeInsets.symmetric(horizontal: 17.5, vertical: 8),
                            child: Row(
                              spacing: 19.5,
                              children: [
                                LineIcon(item.icon, size: 27, color: item.isWarning ? FeedTone.warn : FeedTone.ink),
                                Expanded(
                                  child: Text(
                                    item.label,
                                    style: FeedText.s16.tint(item.isWarning ? FeedTone.warn : FeedTone.ink),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);
