import 'package:flutter/material.dart';

/// 아래에서 올라오는 판. 하단 탭까지 덮고, 키보드가 뜨면 그 위로 올라가며, 스크롤바를 보이지 않는다.
/// 내용이 길 수 있으면 [builder]에서 스크롤을 감싼다.
Future<T?> showAppBottomSheet<T>(BuildContext context, {required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: _KeyboardPadding(child: SafeArea(top: false, child: builder(context))),
    ),
  );
}

/// 키보드 높이만큼 아래를 띄운다. 판을 열기 전부터 떠 있던 키보드는 곧 내려가므로 띄우지 않는다.
/// 띄우면 올라오던 판이 키보드를 따라 다시 내려온다.
class _KeyboardPadding extends StatefulWidget {
  const _KeyboardPadding({required this.child});

  final Widget child;

  @override
  State<_KeyboardPadding> createState() => _KeyboardPaddingState();
}

class _KeyboardPaddingState extends State<_KeyboardPadding> {
  double? _height;
  bool _isLeaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final before = _height, height = MediaQuery.viewInsetsOf(context).bottom;
    // 다 내려갔거나 판 안의 칸을 눌러 다시 올라오면 그때부터 따라간다
    _isLeaving = height > 0 && (before == null || (_isLeaving && height <= before));
    _height = height;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: _isLeaving ? 0 : _height!),
    child: widget.child,
  );
}
