import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../me_providers.dart';
import '../providers/me_data_providers.dart';
import '../providers/me_open_provider.dart';
import 'detail_layout.dart';
import 'me_view.dart';

/// 학적, 관심 분야, 하고 싶은 일, 크레딧. 로그아웃과 탈퇴는 설정에 있다.
class AccountView extends ConsumerStatefulWidget {
  const AccountView({super.key, required this.me});

  final Me me;

  @override
  ConsumerState<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends ConsumerState<AccountView> {
  bool _busy = false;
  bool _adding = false;

  Future<void> _change(NoticeCategory category, {required bool isAdding}) async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    final container = ProviderScope.containerOf(context);
    String message;
    var kind = NoticeKind.done;
    try {
      final repository = ref.read(meRepositoryProvider);
      await (isAdding ? repository.addInterest(category) : repository.removeInterest(category));
      container.invalidate(meProvider);
      container.invalidate(eligibleProvider);
      message = isAdding ? '관심 분야에 넣었어요' : '관심 분야에서 뺐어요';
      if (!isAdding) kind = NoticeKind.undone;
    } catch (error) {
      message = errorMessageOf(error);
      kind = NoticeKind.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    showNotice(
      context,
      message,
      kind: kind,
      actionLabel: kind == NoticeKind.undone ? '다시 넣기' : null,
      onAction: () => _change(category, isAdding: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    final grade = me.grade;
    final school = [?me.major, if (grade != null) '$grade학년', ?me.enrollmentStatus];
    return DetailLayout(
      children: [
        _Item(label: '학적', child: _value(context, school.isEmpty ? '–' : school.join(' · '))),
        const Divider(),
        _Item(label: '관심 분야', child: _interests()),
        const Divider(),
        _Item(label: '하고 싶은 일', child: _careerGoal(me.careerGoal)),
        if (me.credit case final credit?) ...[
          const Divider(),
          _Item(label: '남은 크레딧', child: _value(context, commaText(credit))),
        ],
      ],
    );
  }

  Widget _value(BuildContext context, String text) => Text(text, style: Theme.of(context).textTheme.bodyLarge);

  Widget _careerGoal(String goal) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _value(context, goal.isEmpty ? '아직 적지 않았어요' : goal),
      AppLinkButton(
        label: goal.isEmpty ? '하고 싶은 일 적기' : '하고 싶은 일 고치기',
        onPressed: () => ref.read(meOpenProvider.notifier).view(MeView.careerGoal),
      ),
    ],
  );

  // 하나는 남아야 해서 마지막 하나에는 빼는 버튼이 없다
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
          children: [
            for (final category in picked)
              AppChip(
                label: category.label,
                selected: true,
                isRemovable: picked.length > 1,
                onTap: picked.length > 1 ? () => _change(category, isAdding: false) : null,
              ),
          ],
        ),
        if (_adding && rest.isNotEmpty) ...[
          const MutedText('넣고 싶은 분야를 눌러 보세요'),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final category in rest)
                AppChip(label: category.label, selected: false, onTap: () => _change(category, isAdding: true)),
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
