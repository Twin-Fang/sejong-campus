import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/auth_providers.dart';
import '../../../auth/domain/entities/profile.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../auth/presentation/widgets/profile_form.dart';
import '../providers/me_data_providers.dart';

const _infoPath = 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 11v5M12 7.8v.1';

/// 직접 적는 값 하나를 고치는 화면. 첫 설정의 질문 화면과 같은 모양이다.
class ProfileEditor extends ConsumerStatefulWidget {
  const ProfileEditor({
    super.key,
    required this.field,
    required this.initial,
    required this.major,
    required this.onClose,
    this.fromSchool = false,
  });

  final ProfileField field;
  final ProfileEntry? initial;
  final String? major;
  final VoidCallback onClose;

  /// [initial]이 학교에서 받은 값이다. 지울 수 없고 고칠 수만 있다.
  final bool fromSchool;

  @override
  ConsumerState<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends ConsumerState<ProfileEditor> {
  bool _busy = false;

  /// [entry]가 null이면 지운다.
  Future<void> _save(ProfileEntry? entry, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    // 저장하는 사이에 화면을 닫아도 새 값을 받게 먼저 잡아 둔다
    final container = ProviderScope.containerOf(context);
    try {
      await ref.read(authRepositoryProvider).saveProfile(widget.field, entry);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showErrorNotice(context, errorMessageOf(error));
      return;
    }
    container.invalidate(meProvider);
    container.invalidate(eligibleProvider);
    if (!mounted) return;
    showNotice(context, done);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return ProfileForm(
      field: field,
      initial: widget.initial,
      major: widget.major,
      onSave: (entry) => _save(entry, '저장했어요'),
      builder: (context, fields, ready, submit) => AuthLayout(
        footer: [
          PrevNextRow(
            prev: AppButton(label: '닫기', neutral: true, onPressed: widget.onClose),
            next: AppButton(label: '저장하기', neutral: !ready, onPressed: _busy ? null : submit),
          ),
          if (widget.initial != null && !widget.fromSchool)
            AppLinkButton(
              label: field == ProfileField.gpa ? '지우고 학교 성적 쓰기' : '적은 값 지우기',
              onPressed: _busy ? null : () => _save(null, '적은 값을 지웠어요'),
            ),
        ],
        children: [
          Text(field == ProfileField.gpa ? field.title : field.ask, style: textTheme.headlineMedium),
          const SizedBox(height: AppSpace.s12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s10,
            children: [
              LineIcon(_infoPath, size: 20, color: colors.fgSubtle),
              Expanded(
                child: Text(
                  widget.fromSchool ? '학교에서 받은 성적으로 채웠어요. 다르면 고칠 수 있어요.' : field.why,
                  style: textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s24),
          fields,
        ],
      ),
    );
  }
}
