import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/section_failed.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../providers/club_data_providers.dart';
import 'club_parts.dart';
import 'club_sheet.dart';

/// 질문을 불러올 지난 신청서를 고른다. 고른 신청서로 닫힌다.
class PastFormsSheet extends ConsumerWidget {
  const PastFormsSheet({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forms = ref.watch(pastEventFormsProvider(clubId));
    return ClubSheet(
      title: '어떤 신청서를 불러올까요?',
      about: '지금 적은 질문 대신 넣어요. 불러온 뒤 고칠 수 있어요.',
      children: [
        if (forms.value case final found?) ...[
          if (found.isEmpty) const ClubNote('신청서로 받은 행사가 생기면 여기에서 불러올 수 있어요.'),
          for (final it in found)
            ClubTapRow(
              title: it.name,
              about: '${whenText(it.startsAt)} · 질문 ${it.questions.length}개',
              onTap: () => Navigator.pop(context, it),
            ),
        ] else if (forms.hasError && !forms.isLoading)
          SectionFailed('지난 신청서를 불러오지 못했어요.', onRetry: () => ref.invalidate(pastEventFormsProvider(clubId)))
        else
          const ClubNote('불러오고 있어요'),
      ],
    );
  }
}
