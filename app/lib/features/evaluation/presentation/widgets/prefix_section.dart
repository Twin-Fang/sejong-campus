import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../me/presentation/widgets/detail_layout.dart';

/// 강의의견마다 앞에 넣을 문구. 학교가 정한 글자 수를 채우기 쉽게 한다.
class PrefixSection extends ConsumerStatefulWidget {
  const PrefixSection({super.key});

  @override
  ConsumerState<PrefixSection> createState() => _PrefixSectionState();
}

class _PrefixSectionState extends ConsumerState<PrefixSection> {
  late final _good = TextEditingController(text: ref.read(appSettingsProvider).opinionPrefix.good);
  late final _improve = TextEditingController(text: ref.read(appSettingsProvider).opinionPrefix.improve);

  @override
  void dispose() {
    _good.dispose();
    _improve.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    await ref.read(appSettingsProvider).setOpinionPrefix((good: _good.text.trim(), improve: _improve.text.trim()));
    if (mounted) showNotice(context, '저장했어요. 다음에 여는 의견부터 넣을게요.');
  }

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text('의견 앞에 늘 넣을 문구', style: Theme.of(context).textTheme.bodyLarge),
    shape: const Border(),
    collapsedShape: const Border(),
    maintainState: true,
    tilePadding: EdgeInsets.zero,
    childrenPadding: const EdgeInsets.only(bottom: AppSpace.s20),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const MutedText('한 번 적어 두면 과목마다 의견 맨 앞에 넣어 드려요. 과목 화면에서 고칠 수 있어요.'),
      const SizedBox(height: AppSpace.s20),
      _field('좋았던 점 앞', '예: 한 학기 동안 열심히 가르쳐 주셔서 감사합니다.', _good),
      const SizedBox(height: AppSpace.s20),
      _field('개선할 점 앞', '예: 전반적으로 만족해서 크게 바꿀 점은 없었습니다.', _improve),
      const SizedBox(height: AppSpace.s20),
      AppButton(label: '문구 저장하기', neutral: true, onPressed: _save),
    ],
  );

  Widget _field(String label, String hint, TextEditingController controller) => AppTextField(
    label: label,
    hint: hint,
    controller: controller,
    maxLength: 200,
    minLines: 2,
    maxLines: 4,
    keyboardType: TextInputType.multiline,
    textInputAction: TextInputAction.newline,
  );
}
