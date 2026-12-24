import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../me_providers.dart';
import '../providers/me_data_providers.dart';
import 'detail_layout.dart';
import 'me_view.dart';

/// 프로필: 학적, 관심 분야, 하고 싶은 일, 크레딧. 로그아웃과 탈퇴는 설정에 있다.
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

  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    final grade = me.grade;
    final school = [?me.major, if (grade != null) '$grade학년', ?me.enrollmentStatus];
    return DetailLayout(
      title: MeView.account.title,
      onBack: widget.onBack,
      children: [
        _Item(label: '학적', child: _value(context, school.isEmpty ? '–' : school.join(' · '))),
        const Divider(),
        _Item(label: '관심 분야', child: _interests()),
        const Divider(),
        _Item(label: '하고 싶은 일', child: _value(context, me.careerGoal.isEmpty ? '아직 적지 않았어요' : me.careerGoal)),
        if (me.credit case final credit?) ...[
          const Divider(),
          _Item(label: '남은 크레딧', child: _value(context, commaText(credit))),
        ],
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
      spacing: AppSpace.s10,
      children: [
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [for (final category in picked) AppChip(label: category.label, selected: true, onTap: null)],
        ),
        if (_adding && rest.isNotEmpty) ...[
          const MutedText('넣고 싶은 분야를 눌러 보세요'),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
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
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s4,
        children: [MutedText(label), child],
      ),
    );
  }
}
