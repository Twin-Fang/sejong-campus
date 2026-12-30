import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club_office.dart';
import '../interview_labels.dart';
import '../providers/club_data_providers.dart';
import 'club_member_view.dart';
import 'club_parts.dart';
import 'interview_slots.dart';
import 'write_sheet.dart';

/// 지원자의 면접: 되는 시간을 고르고, 정해진 시간을 보고 바꿔 달라고 한다.
class MyInterview extends ConsumerStatefulWidget {
  const MyInterview({super.key, required this.itemKey, required this.application});

  final ClubItemKey itemKey;
  final MyApplication application;

  @override
  ConsumerState<MyInterview> createState() => _MyInterviewState();
}

class _MyInterviewState extends ConsumerState<MyInterview> with OneRequest {
  late List<DateTime> _picked = [...?widget.application.interview.available];
  bool _isEditing = false;

  Future<void> _run(Future<void> Function() action, String done) async {
    if (!await send(action) || !mounted) return;
    showNotice(context, done);
    setState(() => _isEditing = false);
    ref.invalidate(recruitFormProvider(widget.itemKey));
    ref.invalidate(myClubWorkProvider);
  }

  Future<void> _answer(List<DateTime> slots, String? note) => _run(
    () => ref.read(clubOfficeRepositoryProvider).answerInterview(widget.itemKey.clubId, widget.itemKey.id, slots, note),
    slots.isEmpty ? '동아리에 알렸어요' : '되는 시간을 보냈어요',
  );

  Future<void> _answerNone() async {
    final note = await showWriteSheet(
      context,
      title: '언제가 괜찮아요?',
      about: '동아리에 전할게요.',
      field: '되는 시간',
      hint: '평일은 20시 이후에 갈 수 있어요',
      actionLabel: '동아리에 알리기',
      maxLength: 200,
    );
    if (note != null) await _answer(const [], note);
  }

  Future<void> _askChange() async {
    final reason = await showWriteSheet(
      context,
      title: '시간을 바꿔 달라고 할까요?',
      about: '동아리가 확인하기 전까지는 지금 시간이 그대로예요.',
      field: '까닭과 되는 시간',
      hint: '수업이 늦게 끝나요. 수요일은 다 괜찮아요',
      actionLabel: '동아리에 보내기',
      maxLength: 200,
    );
    if (reason == null) return;
    await _run(
      () => ref.read(clubOfficeRepositoryProvider).askInterviewChange(widget.itemKey.clubId, widget.itemKey.id, reason),
      '동아리에 보냈어요',
    );
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _children(context));

  List<Widget> _children(BuildContext context) {
    final application = widget.application;
    final interview = application.interview, schedule = application.schedule;
    final documentPassed = application.documentPassed;
    if (schedule == null) {
      return [ClubHeading(documentPassed ? '서류에 합격했어요' : '곧 면접 시간을 정해요'), const ClubNote('동아리가 면접 시간을 열면 알려 드려요.')];
    }
    final place = schedule.draft.place, until = whenText(schedule.draft.answerUntil), available = interview.available;
    final facts = [
      ClubFact('걸리는 시간', '${schedule.draft.minutes}분'),
      ClubFact('장소', place),
      if (RegExp(r'^https?://\S+$').hasMatch(place)) ClubButtons([('회의 링크 열기', () => openLink(context, place))]),
    ];
    if (interview.sent) {
      final isWaiting = isChangeWaiting(interview);
      return [
        const ClubHeading('면접 시간이 정해졌어요'),
        Text(interviewTime(interview.at!), style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        ...facts,
        if (isWaiting)
          const ClubNote('시간을 바꿔 달라고 보냈어요. 동아리가 확인하기 전까지는 지금 시간이 그대로예요.')
        else if (interview.changeKept)
          const ClubNote('동아리가 시간을 바꾸기 어렵다고 했어요. 정해진 시간에 만나요.'),
        if (!isWaiting) ClubButtons([('시간 바꿔 달라고 하기', isBusy ? null : _askChange)]),
      ];
    }
    if (!schedule.answerOpen || (available != null && !_isEditing)) {
      return [
        ClubHeading(
          available == null
              ? '면접 시간을 정하고 있어요'
              : available.isEmpty
              ? '맞는 시간이 없다고 알렸어요'
              : '되는 시간 ${available.length}개를 보냈어요',
        ),
        ClubNote(
          '${available == null ? '답을 받는 때가 지나서 동아리가 직접 정해요.' : '시간이 정해지면 알려 드려요.'}'
          '${schedule.answerOpen ? ' $until까지 고칠 수 있어요.' : ''}',
        ),
        if (available != null && available.isNotEmpty) InterviewSlots(slots: available),
        if (interview.note case final note?) ClubNote(note),
        if (schedule.answerOpen) ClubButtons([('고른 시간 고치기', () => setState(() => _isEditing = true))]),
      ];
    }
    return [
      ClubHeading('${documentPassed ? '서류에 합격했어요. ' : ''}면접할 수 있는 시간을 모두 골라 주세요'),
      ClubNote('많이 고를수록 시간을 맞추기 쉬워요. $until까지 받아요.'),
      ...facts,
      InterviewSlots(
        slots: schedule.slots,
        isPicked: (slot) => _picked.any(slot.isAtSameMomentAs),
        onPick: (slot) => setState(
          () => _picked = _picked.any(slot.isAtSameMomentAs)
              ? [..._picked.where((it) => !it.isAtSameMomentAs(slot))]
              : [..._picked, slot],
        ),
      ),
      const SizedBox(height: AppSpace.s12),
      AppButton(
        label: _picked.isEmpty ? '시간을 골라 주세요' : '되는 시간 ${_picked.length}개 보내기',
        onPressed: isBusy || _picked.isEmpty ? null : () => _answer(_picked, null),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: AppLinkButton(label: '맞는 시간이 없어요', onPressed: isBusy ? null : _answerNone),
      ),
    ];
  }
}
