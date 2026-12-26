import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../meet/presentation/meet_labels.dart' show askLeave;

/// 앞 화면으로 돌아간다. 지나온 화면이 없으면(알림에서 바로 열었으면) [fallback]으로 간다.
void leaveTo(BuildContext context, String fallback) => context.canPop() ? context.pop() : context.go(fallback);

/// 폼이 적는 것. 로그인이 풀려도 남기고([KeepsDraft]), 처음과 달라졌는지 안다. JSON으로 바꿀 수 있는 값만 담는다.
mixin ClubDraft<W extends ConsumerStatefulWidget> on KeepsDraft<W, Map<String, Object?>> {
  late final String _first;

  @override
  void initState() {
    _first = jsonEncode(draft);
    super.initState();
  }

  bool get isDirty => jsonEncode(draft) != _first;

  /// 입력 칸이 바뀌면 보내기 버튼과 나갈 때 물을지를 다시 정한다.
  void redraw([Object? _]) => setState(() {});
}

/// 입력 칸을 늘어놓고 아래에 보내기 버튼을 둔 화면. 적은 것이 있으면 나가기 전에 묻는다.
class ClubForm extends StatefulWidget {
  const ClubForm({
    super.key,
    required this.title,
    required this.children,
    required this.submitLabel,
    required this.doneMessage,
    required this.isDirty,
    required this.onSubmit,
    this.isReady = true,
    this.leaveTitle = '저장하지 않고 나갈까요?',
    this.leaveMessage = '적은 내용이 사라져요.',
    this.fallback = '/clubs/mine',
    this.onBack,
    this.onNext,
  });

  final String title;
  final List<Widget> children;
  final String submitLabel;

  /// 끝난 뒤의 화면이 스스로 알리면 null이다.
  final String? doneMessage;
  final bool isDirty;
  final bool isReady;
  final String leaveTitle;
  final String leaveMessage;

  /// 지나온 화면이 없을 때 돌아갈 곳.
  final String fallback;

  /// 끝나면 [doneMessage]를 알리고, 돌려준 주소로 바꾼다. null이면 앞 화면으로 돌아간다.
  final Future<String?> Function() onSubmit;

  /// 여러 화면으로 나뉜 폼의 앞 화면. 없으면 이 화면에서 나간다.
  final VoidCallback? onBack;

  /// 여러 화면으로 나뉜 폼의 다음 화면. 있으면 [onSubmit]으로 보내지 않는다.
  final VoidCallback? onNext;

  @override
  State<ClubForm> createState() => _ClubFormState();
}

class _ClubFormState extends State<ClubForm> {
  bool _sending = false;

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sending = true);
    String? next;
    final done = await attempt(context, () async => next = await widget.onSubmit());
    if (!mounted) return;
    if (!done) {
      setState(() => _sending = false);
      return;
    }
    AppHaptics.success();
    if (widget.doneMessage case final message?) showNotice(context, message);
    if (next case final next?) {
      context.pushReplacement(next);
    } else {
      leaveTo(context, widget.fallback);
    }
  }

  Future<void> _leave() async {
    if (_sending) return;
    if (await askLeave(context, title: widget.leaveTitle, message: widget.leaveMessage) && mounted) {
      leaveTo(context, widget.fallback);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackScaffold(
      title: widget.title,
      // 적은 것이 없으면 밀어서 뒤로 가는 기본 동작을 그대로 쓴다
      onBack: _sending ? _leave : widget.onBack ?? (widget.isDirty ? _leave : null),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.s20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s20,
                children: widget.children,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: AppButton(
              label: _sending ? '보내고 있어요' : widget.submitLabel,
              onPressed: _sending || !widget.isReady ? null : widget.onNext ?? _submit,
            ),
          ),
        ],
      ),
    );
  }
}
