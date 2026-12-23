import 'package:flutter/material.dart';

/// 화면 아래에 잠깐 뜨는 알림. 새 알림이 앞의 것을 밀어낸다. 버튼이 있으면 누를 틈을 주려고 더 오래 머문다.
void showNotice(BuildContext context, String message, {String? actionLabel, VoidCallback? onAction}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(milliseconds: actionLabel == null ? 2500 : 5000),
        persist: false,
        action: actionLabel == null ? null : SnackBarAction(label: actionLabel, onPressed: () => onAction?.call()),
      ),
    );
}
