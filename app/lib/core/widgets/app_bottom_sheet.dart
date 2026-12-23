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
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(top: false, child: builder(context)),
      ),
    ),
  );
}
