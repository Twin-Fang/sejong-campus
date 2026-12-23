import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../auth/auth_providers.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../me_providers.dart';
import '../providers/me_data_providers.dart';
import 'detail_layout.dart';
import 'me_view.dart';

/// 계정: 학적, 관심 분야, 로그인 기간, 로그아웃과 탈퇴.
class AccountView extends ConsumerStatefulWidget {
  const AccountView({super.key, required this.me, required this.onBack});

  final Me me;
  final VoidCallback onBack;

  @override
  ConsumerState<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends ConsumerState<AccountView> {
  bool _busy = false;
  bool _adding = false;

  Future<void> _addInterest(NoticeCategory category) async {
    if (_busy) return;
    setState(() => _busy = true);
    final container = ProviderScope.containerOf(context);
    String message;
    try {
      await ref.read(meRepositoryProvider).addInterest(category);
      container.invalidate(meProvider);
      container.invalidate(eligibleProvider);
      message = '관심 분야에 넣었어요';
    } catch (error) {
      message = errorMessageOf(error);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    showNotice(context, message);
  }

  Future<void> _logout() async {
    if (!await showConfirmDialog(context, title: '로그아웃할까요?', confirmLabel: '로그아웃하기') || !mounted) return;
    // 로그인이 풀리면 이 화면이 닫히므로 라우터와 알림 자리를 먼저 잡아 둔다
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).logout();
    } on AppException catch (error) {
      // 서버에 닿지 못해도 이 기기의 로그인은 지워진다. 지우지 못한 때만 알린다
      if (error.reason == 'SESSION_NOT_CLEARED') messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
    _goHome(router);
  }

  Future<void> _withdraw() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '정말 탈퇴할까요?',
      message:
          '커뮤니티에 쓴 글과 댓글, 붙인 파일, 저장한 공지와 관심 분야, 프로필, 포털과 학사정보시스템, 두드림에서 받은 정보, 남은 크레딧을 모두 지워요. '
          '지운 정보는 되돌릴 수 없어요. 가입 크레딧과 일일 보상을 받은 기록은 학번을 알아볼 수 없게 바꿔 남기고, 이용 제한을 받은 기록은 학번과 함께 남겨요.',
      confirmLabel: '탈퇴하기',
    );
    if (!confirmed || !mounted) return;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).withdraw();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessageOf(error))));
      if (mounted) setState(() => _busy = false);
      return;
    }
    _goHome(router);
  }

  // 답을 기다리는 사이에 다른 화면으로 갔으면 그대로 둔다. 로그인이 풀려 여기에서 밀려난 로그인 화면은 내 것이다
  void _goHome(GoRouter router) {
    final now = router.routerDelegate.currentConfiguration;
    final top = now.lastOrNull?.matchedLocation;
    if (top == '/me' || (top == '/login' && now.uri.queryParameters['from'] == '/me')) router.go('/');
  }

  // 로그인은 학기가 끝나는 날 0시(한국 시각)에 풀린다. 화면에는 그 전날을 적는다
  String get _lastDay {
    final day = widget.me.sessionExpiresAt.toUtc().add(const Duration(hours: 9)).subtract(const Duration(days: 1));
    return '${day.year}년 ${day.month}월 ${day.day}일';
  }

  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    final grade = me.grade;
    final school = [?me.major, if (grade != null) '$grade학년', ?me.enrollmentStatus];
    return DetailLayout(
      title: MeView.account.title,
      onBack: widget.onBack,
      footer: [
        AppButton(label: '로그아웃', neutral: true, onPressed: _busy ? null : _logout),
        AppLinkButton(label: '탈퇴하기', onPressed: _busy ? null : _withdraw),
      ],
      children: [
        _Item(label: '학적', child: _value(context, school.isEmpty ? '–' : school.join(' · '))),
        const Divider(),
        _Item(label: '관심 분야', child: _interests()),
        const Divider(),
        _Item(label: '하고 싶은 일', child: _value(context, me.careerGoal.isEmpty ? '아직 적지 않았어요' : me.careerGoal)),
        const Divider(),
        if (me.credit case final credit?) _Item(label: '남은 크레딧', child: _value(context, commaText(credit))),
        const Divider(),
        _Item(label: '로그인', child: _value(context, '$_lastDay까지 유지돼요')),
      ],
    );
  }

  Widget _value(BuildContext context, String text) => Text(text, style: Theme.of(context).textTheme.bodyLarge);

  // 서버에는 관심 분야를 빼는 길이 없어 넣기만 한다
  Widget _interests() {
    final picked = widget.me.interests;
    final rest = [
      for (final category in NoticeCategory.values)
        if (!picked.contains(category)) category,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final category in picked) AppChip(label: category.label, selected: true, onTap: null)],
        ),
        if (_adding && rest.isNotEmpty) ...[
          const MutedText('넣고 싶은 분야를 눌러 보세요'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in rest)
                AppChip(label: category.label, selected: false, onTap: () => _addInterest(category)),
            ],
          ),
        ] else if (rest.isNotEmpty)
          AppLinkButton(label: '관심 분야 더 넣기', onPressed: () => setState(() => _adding = true)),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: [MutedText(label), child]),
    );
  }
}
