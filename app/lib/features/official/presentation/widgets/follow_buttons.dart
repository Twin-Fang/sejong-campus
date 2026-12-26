import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../domain/entities/official.dart';
import '../../official_providers.dart';
import '../providers/official_data_providers.dart';

/// 팔로우와 새 글 알림. 둘은 따로 켠다.
class FollowButtons extends ConsumerStatefulWidget {
  const FollowButtons(this.account, {super.key});

  final OfficialProfile account;

  @override
  ConsumerState<FollowButtons> createState() => _FollowButtonsState();
}

class _FollowButtonsState extends ConsumerState<FollowButtons> {
  bool _busy = false;

  Future<void> _change(
    Future<void> Function() change,
    String done, {
    required bool following,
    required bool notified,
    NoticeKind kind = NoticeKind.done,
  }) async {
    final provider = officialProfileProvider(widget.account.id);
    setState(() => _busy = true);
    final changed = await attempt(context, change);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!changed) return;
    AppHaptics.light();
    ref.read(provider.notifier).put(widget.account.withFollow(following: following, notified: notified));
    showNotice(context, done, kind: kind);
  }

  Future<void> _follow() => _change(
    () => ref.read(officialRepositoryProvider).setFollowing(widget.account.id, following: true),
    '팔로우했어요. 새 글 알림은 따로 켤 수 있어요',
    following: true,
    notified: false,
  );

  Future<void> _leave() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '팔로우를 끊을까요?',
      message: '${widget.account.name}의 새 글 알림도 함께 꺼요.',
      confirmLabel: '팔로우 끊기',
    );
    if (!confirmed || !mounted) return;
    await _change(
      () => ref.read(officialRepositoryProvider).setFollowing(widget.account.id, following: false),
      '팔로우를 끊었어요',
      following: false,
      notified: false,
      kind: NoticeKind.undone,
    );
  }

  Future<void> _bell() {
    final notified = !widget.account.notified;
    return _change(
      () => ref.read(officialRepositoryProvider).setNotified(widget.account.id, notified: notified),
      notified ? '새 글이 올라오면 알려 줄게요' : '새 글 알림을 껐어요',
      following: true,
      notified: notified,
      kind: notified ? NoticeKind.done : NoticeKind.undone,
    );
  }

  @override
  Widget build(BuildContext context) {
    final OfficialProfile(:following, :notified) = widget.account;
    if (!following) return AppButton(label: '팔로우하기', onPressed: _busy ? null : _follow);
    return ButtonsInRow([
      AppButton(label: '팔로우하고 있어요', neutral: true, onPressed: _busy ? null : _leave),
      AppButton(label: notified ? '새 글 알림 끄기' : '새 글 알림 받기', neutral: notified, onPressed: _busy ? null : _bell),
    ]);
  }
}

/// 나란히 놓는 두 버튼. 큰 글자에서는 이름이 끊기지 않게 위아래로 놓는다.
class ButtonsInRow extends StatelessWidget {
  const ButtonsInRow(this.buttons, {super.key});

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) > 1.3
      ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: buttons)
      : Row(
          spacing: AppSpace.s8,
          children: [for (final button in buttons) Expanded(child: button)],
        );
}
