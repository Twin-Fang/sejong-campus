import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../club/presentation/widgets/club_member_view.dart' show OneRequest;
import '../../../club/presentation/widgets/club_parts.dart';
import '../../../club/presentation/widgets/club_sheet.dart';
import '../../domain/entities/official.dart';
import '../../official_providers.dart';

/// 학번으로 찾아 이름과 학과를 확인한 뒤에 넣는다. 넣은 학생의 이름으로 닫힌다.
class AddOperatorSheet extends ConsumerStatefulWidget {
  const AddOperatorSheet(this.account, {super.key});

  final OfficialProfile account;

  @override
  ConsumerState<AddOperatorSheet> createState() => _AddOperatorSheetState();
}

class _AddOperatorSheetState extends ConsumerState<AddOperatorSheet> with OneRequest {
  final _studentId = TextEditingController();
  OfficialCandidate? _found;

  @override
  void dispose() {
    _studentId.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    final studentId = _studentId.text.trim();
    if (studentId.isEmpty || isBusy) return;
    OfficialCandidate? found;
    await send(
      () async => found = await ref.read(officialRepositoryProvider).findCandidate(widget.account.id, studentId),
    );
    if (found != null && mounted) setState(() => _found = found);
  }

  Future<void> _add(OfficialCandidate found) async {
    final added = await send(
      () => ref.read(officialRepositoryProvider).addOperator(widget.account.id, found.studentId),
    );
    if (added && mounted) Navigator.pop(context, found.name);
  }

  @override
  Widget build(BuildContext context) {
    if (_found case final found?) {
      return ClubSheet(
        title: '${found.name} 님을 운영자로 넣을까요?',
        about: '${widget.account.name} 이름으로 글과 스토리를 올리고 댓글을 달 수 있어요. 넣으면 바로 운영자가 되고 알림이 가요.',
        actionLabel: '운영자로 넣기',
        onAction: isBusy ? null : () => _add(found),
        children: [
          ClubTapRow(
            title: found.name,
            about: found.major ?? '',
            lead: AvatarImage(found.avatar, size: 48),
            onTap: null,
          ),
        ],
      );
    }
    return ClubSheet(
      title: '누구를 넣을까요?',
      actionLabel: '학생 찾기',
      onAction: isBusy || _studentId.text.trim().isEmpty ? null : _find,
      children: [
        AppTextField(
          label: '넣을 학생의 학번',
          controller: _studentId,
          keyboardType: TextInputType.number,
          maxLength: 20,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _find(),
        ),
      ],
    );
  }
}
