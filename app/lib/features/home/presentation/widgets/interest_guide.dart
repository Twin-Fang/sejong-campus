import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../home_providers.dart';

/// 관심 분야가 없는 학생에게 고르게 한다. 고르면 내 정보가 바뀌어 홈이 추천을 다시 부른다.
class InterestGuide extends ConsumerStatefulWidget {
  const InterestGuide({super.key});

  @override
  ConsumerState<InterestGuide> createState() => _InterestGuideState();
}

class _InterestGuideState extends ConsumerState<InterestGuide> {
  final _picked = <NoticeCategory>{};
  bool _all = false;
  bool _saving = false;
  // 홈 화면은 로그인이 바뀌면 새로 만들어지므로 다른 학생에게 이어지지 않는다
  bool _later = false;

  Future<void> _submit() async {
    setState(() => _saving = true);
    var added = false;
    try {
      // 서버는 한 번에 하나씩 받는다
      for (final category in _picked) {
        await ref.read(homeRepositoryProvider).addInterest(category);
        added = true;
      }
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (added) ref.invalidate(meProvider);
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(meProvider);
    final me = student.isReloading ? null : student.value;
    if (me == null || me.interests.isNotEmpty || _later) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          Text('어떤 소식이 궁금해요?', style: textTheme.titleLarge),
          Text('고르면 나에게 맞는 공지, 공모전, 대외활동이 늘어나요.', style: textTheme.bodyMedium),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final category in _all ? NoticeCategory.values : NoticeCategory.values.take(6))
                AppChip(
                  label: category.label,
                  selected: _picked.contains(category),
                  onTap: () => setState(() {
                    if (!_picked.remove(category)) _picked.add(category);
                  }),
                ),
              if (!_all) AppChip(label: '더 보기', selected: false, onTap: () => setState(() => _all = true)),
            ],
          ),
          AppButton(
            label: _saving ? '저장하고 있어요' : (_picked.isEmpty ? '관심 분야를 골라 보세요' : '${_picked.length}개 골랐어요 · 추천 받기'),
            onPressed: _saving || _picked.isEmpty ? null : _submit,
          ),
          Center(
            child: AppLinkButton(label: '나중에 할게요', onPressed: () => setState(() => _later = true)),
          ),
        ],
      ),
    );
  }
}
