import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/solid_art.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../domain/entities/profile.dart';
import 'auth_layout.dart';
import 'profile_form.dart';

const _infoPath = 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 11v5M12 7.8v.1';

/// 첫 설정의 셋째 단계 "더 알려 주기": 넣고 싶은 것만 넣는 줄 셋과, 줄마다 질문 하나짜리 화면.
class MoreStep extends StatelessWidget {
  const MoreStep({
    super.key,
    required this.header,
    required this.values,
    required this.asking,
    required this.onAsk,
    required this.onChanged,
    required this.onPrev,
    required this.onNext,
  });

  final Widget header;
  final Map<ProfileField, ProfileEntry> values;

  /// 지금 묻는 항목. 없으면 줄 목록을 보인다.
  final ProfileField? asking;
  final ValueChanged<ProfileField?> onAsk;
  final ValueChanged<Map<ProfileField, ProfileEntry>> onChanged;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final field = asking;
    if (field != null) return _question(context, field);
    return AuthLayout(
      header: header,
      footer: [
        PrevNextRow(
          prev: AppButton(label: '이전', neutral: true, onPressed: onPrev),
          next: AppButton(label: values.isEmpty ? '다음' : '${values.length}개 넣었어요 · 다음', onPressed: onNext),
        ),
      ],
      children: [
        const Center(child: SolidArt(SolidScene.gone, height: stepArtHeight)),
        const SizedBox(height: AppSpace.s12),
        Text('더 알려 주면\n바로 확인해 드려요', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s12),
        Text('공지마다 내가 지원할 수 있는지 알려 드려요. 넣고 싶은 것만 넣어도 돼요. 내 정보에서 언제든 고치거나 지울 수 있어요.', style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s24),
        const Divider(),
        for (final item in ProfileField.values) ...[
          _ProfileRow(field: item, entry: values[item], onTap: () => onAsk(item)),
          const Divider(),
        ],
      ],
    );
  }

  Widget _question(BuildContext context, ProfileField field) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final entry = values[field];
    return ProfileForm(
      key: ValueKey(field),
      field: field,
      initial: entry,
      onSave: (saved) {
        onChanged({...values, field: saved});
        onAsk(null);
      },
      builder: (context, fields, ready, submit) => AuthLayout(
        header: header,
        footer: [
          PrevNextRow(
            prev: AppButton(label: '이전', neutral: true, onPressed: () => onAsk(null)),
            next: AppButton(label: '저장하기', neutral: !ready, onPressed: submit),
          ),
          if (entry != null)
            AppLinkButton(
              label: '적은 값 지우기',
              onPressed: () {
                onChanged({...values}..remove(field));
                onAsk(null);
              },
            ),
        ],
        children: [
          Text(field.ask, style: textTheme.headlineMedium),
          const SizedBox(height: AppSpace.s12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s10,
            children: [
              LineIcon(_infoPath, size: 20, color: colors.fgSubtle),
              Expanded(child: Text(field.why, style: textTheme.bodyMedium)),
            ],
          ),
          const SizedBox(height: AppSpace.s24),
          fields,
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.field, required this.entry, required this.onTap});

  final ProfileField field;
  final ProfileEntry? entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final entry = this.entry;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
        child: Row(
          spacing: AppSpace.s16,
          children: [
            LineIcon(field.iconPath, size: 30, color: entry == null ? colors.fgSubtle : colors.fgBrand),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(field.title, style: textTheme.bodyLarge),
                  Text(field.why, style: textTheme.bodyMedium),
                ],
              ),
            ),
            // 긴 학과 이름은 줄을 바꿔서 왼쪽 글을 밀어내지 않는다
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                entry?.label(field) ?? '넣기',
                textAlign: TextAlign.end,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: AppFont.bold,
                  color: entry == null ? colors.fgSubtle : colors.fgBrand,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
