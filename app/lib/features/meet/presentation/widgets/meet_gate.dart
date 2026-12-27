import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/providers/me_provider.dart';

/// 칠하거나 적는 화면을 내가 누구인지 안 뒤에 연다. 다시 로그인한 직후에는 아직 몰라서 적던 것(KeepsDraft)을 찾지 못한다.
/// 한 번 열었으면 내 정보를 다시 받는 동안에도 닫지 않는다.
class MeetGate extends ConsumerStatefulWidget {
  const MeetGate({super.key, required this.child, this.title = '약속'});

  final Widget child;

  /// 기다리는 동안 머리줄에 보이는 이름.
  final String title;

  @override
  ConsumerState<MeetGate> createState() => _MeetGateState();
}

class _MeetGateState extends ConsumerState<MeetGate> {
  bool _isReady = false;

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    _isReady = _isReady || !me.isLoading || !me.isReloading && me.value != null;
    return _isReady ? widget.child : BackScaffold(title: widget.title, body: const SkeletonForm());
  }
}
