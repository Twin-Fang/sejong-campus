import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../club_providers.dart';
import '../../domain/entities/club_office.dart';
import 'club_member_view.dart';
import 'club_parts.dart';
import 'club_sheet.dart';

// 총동아리연합회가 명부에 쓰는 계열. 서버의 ClubAffiliation과 같다
const _tracks = ['인문사회계열', '경상호텔관광계열', '자연생명계열', 'IT계열', '공과계열', '예체능계열'];

/// 명부의 한 사람: 계열과 학과를 고치고, 고칠 점을 끝내고, 부원에서 뺀다. 끝나면 알릴 글로 닫힌다.
class RosterEntrySheet extends ConsumerStatefulWidget {
  const RosterEntrySheet({super.key, required this.clubId, required this.entry});

  final String clubId;
  final ClubRosterEntry entry;

  @override
  ConsumerState<RosterEntrySheet> createState() => _RosterEntrySheetState();
}

class _RosterEntrySheetState extends ConsumerState<RosterEntrySheet> with OneRequest {
  late final _track = TextEditingController(text: widget.entry.track);
  late final _department = TextEditingController(text: widget.entry.department);

  @override
  void dispose() {
    _track.dispose();
    _department.dispose();
    super.dispose();
  }

  Future<void> _act(Future<void> Function() action, String done) async {
    if (await send(action) && mounted) Navigator.pop(context, done);
  }

  Future<void> _remove() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${widget.entry.name} 님을 부원에서 뺄까요?',
      message: '이 동아리의 채팅방에서도 모두 나가요. 행사에 낸 신청서와 참가비 기록은 남아요. 운영진이 다시 넣을 수 있어요.',
      confirmLabel: '빼기',
    );
    if (!confirmed) return;
    await _act(() => ref.read(clubRepositoryProvider).removeMember(widget.clubId, widget.entry.id), '부원에서 뺐어요');
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry, clubId = widget.clubId, repository = ref.read(clubOfficeRepositoryProvider);
    final track = _track.text.trim(), department = _department.text.trim();
    final isChanged = track != (entry.track ?? '') || department != (entry.department ?? '');
    return ClubSheet(
      title: entry.name,
      about: [entry.studentId, ?entry.phone, ?entry.grade?.label, ?entry.enrollmentStatus].join(' · '),
      actionLabel: '저장하기',
      onAction: isBusy || !isChanged || track.isEmpty
          ? null
          : () => _act(() => repository.editRoster(clubId, entry.id, track: track, department: department), '명부를 고쳤어요'),
      children: [
        if (entry.correction case final correction?) ...[
          ClubTapRow(title: '본인이 보낸 고칠 점', about: correction, onTap: null),
          ClubButtons([
            (
              '고칠 점 끝내기',
              isBusy ? null : () => _act(() => repository.resolveCorrection(clubId, entry.id), '고칠 점을 끝냈어요'),
            ),
          ]),
          const SizedBox(height: AppSpace.s12),
        ],
        AppTextField(label: '계열', controller: _track, maxLength: 50, onChanged: (_) => setState(() {})),
        const SizedBox(height: AppSpace.s8),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final it in _tracks)
              AppChip(label: it, selected: it == track, onTap: () => setState(() => _track.text = it)),
          ],
        ),
        const SizedBox(height: AppSpace.s20),
        AppTextField(label: '학과 (없어도 돼요)', controller: _department, maxLength: 50, onChanged: (_) => setState(() {})),
        const ClubNote('고치면 본인이 다시 확인해야 해요.'),
        ClubButtons([
          if (entry.edited)
            ('학교 정보로 되돌리기', isBusy ? null : () => _act(() => repository.resetRoster(clubId, entry.id), '학교 정보로 되돌렸어요')),
          // 운영진은 운영진 화면에서 먼저 뺀다
          if (entry.grade == null) ('부원에서 빼기', isBusy ? null : _remove),
        ]),
      ],
    );
  }
}
