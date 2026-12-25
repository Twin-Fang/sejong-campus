import 'package:flutter/widgets.dart';

import 'back_scaffold.dart';
import 'confirm_dialog.dart';

/// 적던 것을 두고 나갈지 묻는다. "나가기"를 누르면 true다.
Future<bool> askToLeave(BuildContext context) => showConfirmDialog(
  context,
  title: '쓰던 글을 두고 나갈까요?',
  message: '지금 나가면 적은 내용이 사라져요.',
  closeLabel: '계속 쓰기',
  confirmLabel: '나가기',
);

/// 길게 적는 화면에서 [BackScaffold]의 내용을 감싼다. 뒤로 갈 때(←, 가장자리 밀기, 기기의 뒤로 가기) [isChanged]가 참이면 먼저 묻는다.
/// 올린 뒤의 pop과 pushReplacement, 로그인이 풀려 화면이 바뀌는 것은 묻지 않는다.
class LeaveGuard extends StatefulWidget {
  const LeaveGuard({super.key, required this.isChanged, required this.child});

  /// 적은 것이 처음과 다른지. 새 글이면 적은 것이 있는지다.
  final bool Function() isChanged;
  final Widget child;

  @override
  State<LeaveGuard> createState() => _LeaveGuardState();
}

class _LeaveGuardState extends State<LeaveGuard> {
  late final _scaffold = context.findAncestorStateOfType<BackScaffoldState>();

  bool _isChanged() => widget.isChanged();

  @override
  void initState() {
    super.initState();
    _scaffold?.addGuard(_isChanged);
  }

  @override
  void dispose() {
    _scaffold?.removeGuard(_isChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
