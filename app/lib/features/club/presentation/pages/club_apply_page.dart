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
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_form.dart';

/// 운영진 신청. [clubId]를 주면 그 동아리를 골라 둔다.
class ClubApplyPage extends ConsumerStatefulWidget {
  const ClubApplyPage({super.key, this.clubId});

  final String? clubId;

  @override
  ConsumerState<ClubApplyPage> createState() => _ClubApplyPageState();
}

class _ClubApplyPageState extends ConsumerState<ClubApplyPage> {
  final _role = TextEditingController(), _evidence = TextEditingController();
  late String? _clubId = widget.clubId;

  @override
  void dispose() {
    _role.dispose();
    _evidence.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    // 고르지 않은 채 보내면 서버가 무엇을 채워야 하는지 알려 준다
    await ref
        .read(clubRepositoryProvider)
        .apply(clubId: _clubId, role: _role.text.trim(), evidence: _evidence.text.trim());
    ref.invalidate(myClubsProvider);
  }

  @override
  Widget build(BuildContext context) {
    return BackScaffold(
      title: '운영진으로 신청하기',
      body: switch (ref.watch(clubListProvider)) {
        AsyncValue(value: final clubs?) => _form(clubs),
        AsyncValue(isLoading: true) => const SkeletonForm(),
        AsyncValue(:final error?) => MessageView.error(error, onRetry: () => ref.invalidate(clubListProvider)),
        _ => const SizedBox.shrink(),
      },
    );
  }

  Widget _form(List<ClubSummary> clubs) {
    final textTheme = Theme.of(context).textTheme;
    return ClubForm(
      submitLabel: '신청하기',
      doneMessage: '신청했어요. 확인할게요.',
      onSubmit: _send,
      isChanged: () => _role.text.isNotEmpty || _evidence.text.isNotEmpty,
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
          onChanged: (id) => _clubId = id,
        ),
        AppTextField(label: '맡은 일', hint: '회장', controller: _role, maxLength: 20),
        AppTextField(
          label: '운영진인지 확인할 수 있는 내용',
          hint: '동아리 공식 채널 주소',
          controller: _evidence,
          maxLength: 500,
          minLines: 3,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
        ),
      ],
    );
  }
}
