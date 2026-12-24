import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../router/locations.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../community_providers.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';
import 'pending_view.dart';

/// 로그인하고 커뮤니티 이용에 동의하기 전에는 어느 주소로 들어와도 로그인 안내나 동의 화면이 먼저 나온다.
class CommunityGate extends ConsumerWidget {
  const CommunityGate({super.key, required this.builder});

  final Widget Function(Me me) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(sessionTokenProvider) == null) {
      return MessageView(
        message: '세종대 학생만 쓰는 커뮤니티예요\n로그인하면 글을 보고 쓸 수 있어요.',
        actionLabel: '로그인하고 시작하기',
        onAction: () => context.push(loginLocation()),
      );
    }
    final async = ref.watch(meProvider);
    // 로그인이 바뀌어 다시 읽는 중이면 앞 학생의 값이다
    final me = async.isReloading ? null : async.value;
    if (me == null) {
      return PendingView(
        async: async,
        failed: '커뮤니티를 불러오지 못했어요',
        onRetry: () => ref.invalidate(meProvider),
      );
    }
    return me.communityConsented ? builder(me) : _Consent(me: me);
  }
}

class _Consent extends ConsumerStatefulWidget {
  const _Consent({required this.me});

  final Me me;

  @override
  ConsumerState<_Consent> createState() => _ConsentState();
}

class _ConsentState extends ConsumerState<_Consent> {
  bool _busy = false;

  Future<void> _agree() async {
    setState(() => _busy = true);
    await attempt(context, () async {
      await ref.read(communityRepositoryProvider).consent();
      // 새로 받은 내 정보에 동의가 들어 있으면 이 화면이 사라진다
      if (!mounted) return;
      ref.invalidate(meProvider);
      await ref.read(meProvider.future);
      AppHaptics.success();
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final me = widget.me;
    return AuthLayout(
      footer: [
        AppButton(label: '동의하고 시작하기', onPressed: _busy ? null : _agree),
        AppLinkButton(label: '동의하지 않고 나가기', onPressed: () => context.canPop() ? context.pop() : context.go('/')),
      ],
      children: [
        Text(keepWords('세종대 학생만 쓰는 커뮤니티예요'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        for (final (title, detail) in [
          ('이름은 글마다 골라요', '익명, 반익명, 이름 공개 중에서 골라요. 반익명은 ‘${AuthorDisplay.partial.nameOf(me)}’처럼 보여요.'),
          ('전체 학번은 보여 주지 않아요', '다른 학생에게는 ‘${me.admissionYear}학번’처럼 입학 연도만 보여요.'),
          ('관리자는 누가 썼는지 볼 수 있어요', '신고된 글을 처리할 때 익명 글도 학번과 이름을 확인해요.'),
          ('서로 지켜 주세요', '욕설, 광고, 남의 개인정보가 있는 글은 숨기고, 되풀이하면 한동안 글을 쓸 수 없어요.'),
        ]) ...[
          const SizedBox(height: AppSpace.s16),
          Text(keepWords(title), style: textTheme.titleLarge),
          const SizedBox(height: AppSpace.s4),
          Text(keepWords(detail), style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16)),
          const SizedBox(height: AppSpace.s16),
          const Divider(),
        ],
      ],
    );
  }
}
