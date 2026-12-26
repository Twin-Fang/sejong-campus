import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_form.dart';
import '../widgets/club_parts.dart';

/// 운영진 신청. [clubId]를 주면 그 동아리를 골라 둔다.
class ClubApplyPage extends ConsumerStatefulWidget {
  const ClubApplyPage({super.key, this.clubId});

  final String? clubId;

  @override
  ConsumerState<ClubApplyPage> createState() => _ClubApplyPageState();
}

class _ClubApplyPageState extends ConsumerState<ClubApplyPage>
    with KeepsDraft<ClubApplyPage, Map<String, Object?>>, ClubDraft<ClubApplyPage> {
  final _evidence = TextEditingController();
  late String? _clubId = widget.clubId;
  ClubGrade? _grade;

  @override
  String get draftName => 'club-apply';

  @override
  Map<String, Object?> get draft => {'club': _clubId, 'grade': _grade?.name, 'evidence': _evidence.text};

  @override
  set draft(Map<String, Object?> kept) {
    _clubId = kept['club'] as String?;
    _grade = ClubGrade.values.asNameMap()[kept['grade']];
    _evidence.text = kept['evidence']! as String;
  }

  @override
  void dispose() {
    _evidence.dispose();
    super.dispose();
  }

  Future<String?> _send() async {
    // 고르지 않은 채 보내면 서버가 무엇을 채워야 하는지 알려 준다
    await ref.read(clubRepositoryProvider).apply(clubId: _clubId, grade: _grade, evidence: _evidence.text.trim());
    ref.invalidate(myClubsProvider);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(clubListProvider);
    if (async.value case final clubs?) return _form(clubs);
    return BackScaffold(
      title: '운영진으로 신청하기',
      body: async.hasError && !async.isLoading
          ? MessageView.error(async.error!, onRetry: () => ref.invalidate(clubListProvider))
          : const SkeletonForm(),
    );
  }

  Widget _form(List<ClubSummary> clubs) {
    final textTheme = Theme.of(context).textTheme;
    return ClubForm(
      title: '운영진으로 신청하기',
      submitLabel: '신청하기',
      doneMessage: '신청했어요. 확인할게요.',
      isDirty: isDirty,
      onSubmit: _send,
      children: [
        Text(keepWords('확인이 끝나면 동아리 소개를 고치고 모집 글과 소식을 올릴 수 있어요.'), style: textTheme.bodyMedium),
        Text('동아리', style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
        DropdownButtonFormField<String>(
          initialValue: _clubId,
          isExpanded: true,
          hint: const Text('동아리를 골라 주세요'),
          decoration: InputDecoration(
            filled: true,
            fillColor: context.colors.bgNeutralWeak,
            contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.r3), borderSide: BorderSide.none),
          ),
          items: [for (final club in clubs) DropdownMenuItem(value: club.id, child: Text(club.name))],
          onChanged: (id) => setState(() => _clubId = id),
        ),
        Text('무엇을 맡고 있어요?', style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
        for (final grade in ClubGrade.values.reversed)
          ClubChoice(
            label: grade.label,
            about: grade.about,
            selected: grade == _grade,
            onTap: () => setState(() => _grade = grade),
          ),
        AppTextField(
          label: '운영진인지 확인할 수 있는 내용',
          hint: '동아리 공식 채널 주소',
          controller: _evidence,
          maxLength: 500,
          minLines: 3,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
          onChanged: redraw,
        ),
      ],
    );
  }
}
