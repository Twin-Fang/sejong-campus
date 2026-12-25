import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/friend.dart';
import '../../friend_providers.dart';

const _faceSize = 96.0;

/// QR의 주인을 보이고 친구가 될지 묻는다. QR을 찍은 뒤의 판과, 링크로 연 화면이 함께 쓴다.
class FriendCodeView extends ConsumerStatefulWidget {
  const FriendCodeView({super.key, required this.code, required this.onClose, required this.onAdded});

  final String code;
  final VoidCallback onClose;
  final VoidCallback onAdded;

  @override
  ConsumerState<FriendCodeView> createState() => _FriendCodeViewState();
}

class _FriendCodeViewState extends ConsumerState<FriendCodeView> {
  bool _busy = false;

  Future<void> _add(Friend owner) async {
    final container = ProviderScope.containerOf(context);
    setState(() => _busy = true);
    final done = await attempt(context, () => ref.read(friendRepositoryProvider).addByCode(widget.code));
    if (!mounted) return;
    setState(() => _busy = false);
    if (!done) return;
    AppHaptics.success();
    refreshFriends(container);
    showNotice(context, '${owner.name} 님과 친구가 됐어요');
    widget.onAdded();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final async = ref.watch(codeOwnerProvider(widget.code));
    final owner = async.value;
    final isFriend = owner?.relation == FriendRelation.friend;
    final failed = async.hasError && !async.isLoading;
    final close = AppButton(label: '닫기', neutral: true, onPressed: widget.onClose);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                spacing: AppSpace.s8,
                children: owner != null
                    ? [
                        AvatarImage(owner.avatar, size: _faceSize),
                        const SizedBox(height: AppSpace.s4),
                        Text(
                          keepWords(isFriend ? '${owner.name} 님과 이미 친구예요' : '${owner.name} 님과 친구가 될까요?'),
                          textAlign: TextAlign.center,
                          style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21),
                        ),
                        Text(keepWords(owner.about), textAlign: TextAlign.center, style: textTheme.bodyMedium),
                      ]
                    : failed
                    ? [
                        const SizedBox(height: AppSpace.s16),
                        Text(
                          keepWords(errorMessageOf(async.error!)),
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge,
                        ),
                      ]
                    : const [Skeleton(width: _faceSize, height: _faceSize), Skeleton(width: 200, height: 28)],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s24),
          if (owner == null || isFriend)
            close
          else
            PrevNextRow(
              prev: close,
              next: AppButton(label: '친구 되기', onPressed: _busy ? null : () => _add(owner)),
            ),
        ],
      ),
    );
  }
}
