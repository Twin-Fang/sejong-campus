import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/image_viewer.dart' show saveFile;
import '../../../../core/widgets/notice_toast.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../club_labels.dart';
import '../interview_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/club_sheet.dart';
import '../widgets/decision_buttons.dart';
import '../widgets/interview_slots.dart';
import '../widgets/recruit_steps.dart';
import '../widgets/write_sheet.dart';

/// "합격 1명, 불합격 2명".
String _countText(int accepted, int rejected) =>
    [if (accepted > 0) '합격 $accepted명', if (rejected > 0) '불합격 $rejected명'].join(', ');

enum _Filter {
  all('모두'),
  undecided('정하기 전'),
  accepted('합격'),
  rejected('불합격');

  const _Filter(this.label);

  final String label;

  bool test(RecruitApplication it) => switch (this) {
    all => true,
    undecided => isActive(it) && it.decision == null,
    accepted => it.decision == RecruitDecision.accepted || it.documentPassed,
    rejected => it.decision == RecruitDecision.rejected,
  };
}

/// 모집 글 하나를 단계마다 본다: 지원서, 면접 시간, 면접, 최종 결과.
class RecruitApplicationsPage extends ConsumerStatefulWidget {
  const RecruitApplicationsPage({super.key, required this.id, required this.postId});

  final String id;
  final String postId;

  @override
  ConsumerState<RecruitApplicationsPage> createState() => _RecruitApplicationsPageState();
}

class _RecruitApplicationsPageState extends ConsumerState<RecruitApplicationsPage> with OneRequest {
  late final _provider = recruitApplicationsProvider((clubId: widget.id, id: widget.postId));
  late final _base = '/clubs/${widget.id}/manage';
  int? _picked;
  _Filter _filter = _Filter.all;

  /// 바꾸고 다시 받는다. 거절돼도 그사이 바뀐 것을 보이게 다시 받는다.
  Future<bool> _run(Future<void> Function() action, [String? done]) async {
    final isDone = await send(action);
    if (!mounted) return false;
    if (isDone && done != null) showNotice(context, done);
    ref.invalidate(_provider);
    ref.invalidate(clubManageTasksProvider(widget.id));
    return isDone;
  }

  Future<void> _sendResults(RecruitApplications found) async {
    final ready = found.applications.where((it) => it.decision == RecruitDecision.accepted && it.resultSentAt == null);
    bool isPass(RecruitApplication it) => found.process == RecruitProcess.documentInterview && !it.documentPassed;
    final title = '${_countText(found.readyAccepted, found.readyRejected)}에게 결과를 보낼까요?';
    final about = [
      '보낸 뒤에는 바꿀 수 없어요.',
      if (ready.any(isPass)) '서류에 합격한 학생은 면접 시간을 고르게 돼요.',
      if (ready.any((it) => !isPass(it))) '최종 합격한 학생은 바로 부원이 돼요.',
      if (found.undecided > 0) '정하지 않은 ${found.undecided}명에게는 보내지 않아요.',
    ].join(' ');
    const label = '결과 보내기';
    // 합격한 학생이 없으면 함께 보낼 말도 없다
    final message = found.readyAccepted == 0
        ? (await showConfirmDialog(context, title: title, message: about, confirmLabel: label) ? '' : null)
        : await showWriteSheet(
            context,
            title: title,
            about: about,
            field: '합격한 학생에게 보낼 말 (없어도 돼요)',
            actionLabel: label,
            maxLength: 300,
            optional: true,
          );
    if (message == null || !mounted) return;
    ({int accepted, int rejected})? sent;
    final repository = ref.read(clubOfficeRepositoryProvider);
    await _run(() async => sent = await repository.sendResults(widget.id, widget.postId, message));
    if (!mounted) return;
    if (sent case (:final accepted, :final rejected)) {
      final count = _countText(accepted, rejected);
      showNotice(context, count.isEmpty ? '이미 모두 보냈어요' : '$count에게 결과를 보냈어요');
      setState(() => _picked = null);
      refreshPeople(ref, widget.id);
    }
  }

  Future<void> _download() => send(() async {
    final bytes = await ref.read(clubOfficeRepositoryProvider).downloadApplications(widget.id, widget.postId);
    if (mounted) await saveFile(context, (name: '동아리 지원서.csv', contentType: 'text/csv', bytes: bytes));
  });

  Future<void> _confirm(int planned, int left) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '$planned명에게 면접 시간을 알릴까요?',
      message:
          '알린 뒤에도 한 명씩 옮길 수 있고, 옮기면 그 학생에게 다시 알려요.'
          '${left > 0 ? ' 시간을 못 정한 $left명에게는 알리지 않아요.' : ''}',
      confirmLabel: '확정하고 알리기',
    );
    if (!confirmed) return;
    await _run(() => ref.read(clubOfficeRepositoryProvider).confirmInterview(widget.id, widget.postId), '면접 시간을 알렸어요');
  }

  Future<void> _move(RecruitApplications found, RecruitApplication application) async {
    final interview = found.interview!, others = found.applications.where((it) => it.id != application.id);
    bool isFull(DateTime slot) => seatedAt(others, slot).length >= interview.draft.capacity;
    final state = application.interview;
    final slot = await showAppBottomSheet<DateTime>(
      context,
      builder: (context) => ClubSheet(
        title: '${application.name}, 언제로 할까요?',
        about: '학생이 고른 시간에 표시했어요.${state.sent ? ' 고르면 학생에게 바로 알려요.' : ''}',
        children: [
          InterviewSlots(
            slots: interview.slots,
            isPicked: (slot) => state.at?.isAtSameMomentAs(slot) ?? false,
            isOff: isFull,
            noteOf: (slot) => isFull(slot)
                ? '찼어요'
                : (state.available ?? const []).any(slot.isAtSameMomentAs)
                ? '고른 시간'
                : ' ',
            onPick: (slot) => Navigator.pop(context, slot),
          ),
        ],
      ),
    );
    if (slot == null) return;
    await _run(
      () => ref.read(clubOfficeRepositoryProvider).moveInterview(widget.id, widget.postId, application.id, slot),
      state.sent ? '옮기고 학생에게 알렸어요' : null,
    );
  }

  @override
  Widget build(BuildContext context) => ClubMemberView(
    title: '지원서',
    what: '지원서를',
    provider: _provider,
    builder: _content,
    bottom: (found) {
      final ready = found.readyAccepted + found.readyRejected;
      return ready > 0
          ? AppButton(label: '$ready명에게 결과 보내기', onPressed: isBusy ? null : () => _sendResults(found))
          : null;
    },
  );

  List<Widget> _content(RecruitApplications found, MyClubs mine) {
    final current = currentStep(found),
        step = _picked ?? current,
        hasInterview = found.process != RecruitProcess.document;
    return [
      Semantics(header: true, child: Text(keepWords(found.title), style: Theme.of(context).textTheme.headlineMedium)),
      ClubNote(
        [
          recruitPeriod(found.period),
          [
            '지원서 ${found.total}개',
            if (found.undecided > 0) '정하기 전 ${found.undecided}개',
            if (found.sent > 0) '결과를 보낸 지원서 ${found.sent}개',
          ].join(' · '),
        ].join('\n'),
      ),
      RecruitSteps(
        process: found.process,
        current: current,
        viewing: step,
        onPick: (step) => setState(() => _picked = step),
      ),
      ...switch (step) {
        1 when hasInterview => _planStep(found),
        2 when hasInterview => _meetStep(found),
        _ => _listStep(found, isLast: step == found.process.steps.length - 1),
      },
      const SizedBox(height: AppSpace.s16),
      ClubButtons([
        if (found.total > 0) ('파일로 내려받기', isBusy ? null : _download),
        ('모집 글 고치기', () => context.push('$_base/posts/${widget.postId}')),
      ]),
    ];
  }

  /// 지원서 목록. 마지막 단계에서는 끝난 지원서만 보인다.
  List<Widget> _listStep(RecruitApplications found, {required bool isLast}) {
    final shown = found.applications.where(isLast ? (it) => !isActive(it) : _filter.test).toList();
    return [
      ClubHeading(isLast ? '끝난 지원서' : '지원서', count: '${isLast ? shown.length : found.total}'),
      if (!isLast && found.applications.isNotEmpty) _filters(found.applications),
      if (shown.isEmpty)
        ClubNote(
          isLast
              ? '최종 결과를 보내면 여기에 보여요.'
              : found.applications.isEmpty
              ? '지원서가 오면 여기에 보여요.'
              : '다른 묶음을 골라 보세요.',
        ),
      for (final it in shown)
        ClubTapRow(
          title: it.name,
          about: [
            [?it.major, ?gradeText(it.grade), whenText(it.submittedAt)].join(' · '),
            if (it.memo.isNotEmpty) it.memo,
          ].join('\n'),
          state: isDocument(found.process, it) ? '' : applicationState(it),
          trailing: isDocument(found.process, it) ? _decisionOf(it) : null,
          onTap: () => _openApplication(it),
        ),
      if (!isLast && found.process == RecruitProcess.interview && found.applications.any(isActive))
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s16),
          child: AppButton(label: '면접 시간 정하기', onPressed: () => setState(() => _picked = 1)),
        ),
    ];
  }

  void _openApplication(RecruitApplication it) => context.push('$_base/recruits/${widget.postId}/${it.id}');

  Widget _decisionOf(RecruitApplication it) => DecisionButtons(
    decision: it.decision,
    onChanged: isBusy
        ? null
        : (next) => _run(() => ref.read(clubOfficeRepositoryProvider).decide(widget.id, widget.postId, it.id, next)),
  );

  Widget _filters(List<RecruitApplication> applications) {
    final colors = context.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: AppSpace.s20,
        children: [
          for (final it in _Filter.values)
            Semantics(
              button: true,
              selected: it == _filter,
              child: InkWell(
                onTap: () => setState(() => _filter = it),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(width: 2, color: it == _filter ? colors.fgNeutral : Colors.transparent),
                    ),
                  ),
                  child: Text(
                    '${it.label} ${applications.where(it.test).length}',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontWeight: AppFont.bold, color: it == _filter ? colors.fgNeutral : colors.fgMuted),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 면접 시간을 열고, 답을 모아 시간표를 짜서 알린다.
  List<Widget> _planStep(RecruitApplications found) {
    final repository = ref.read(clubOfficeRepositoryProvider), interview = found.interview;
    void openForm() => context.push('$_base/recruits/${widget.postId}/interview');
    if (interview == null) {
      return [
        const ClubHeading('면접 시간을 열어 주세요'),
        const ClubNote('날짜와 시간을 열면 학생이 되는 시간을 모두 골라요. 그다음 시간표를 짜서 알려요.'),
        const SizedBox(height: AppSpace.s12),
        AppButton(label: '면접 시간 열기', onPressed: openForm),
      ];
    }
    final people = found.applications.where((it) => isInterviewee(found.process, it));
    final hasSent = people.any((it) => it.interview.sent), open = people.where((it) => !it.interview.sent).toList();
    final waiting = open.where((it) => it.interview.available == null).length, answered = open.length - waiting;
    final planned = open.where((it) => it.interview.at != null).toList();
    final left = open.where((it) => it.interview.at == null).toList();
    int ableAt(DateTime slot) =>
        open.where((it) => (it.interview.available ?? const []).any(slot.isAtSameMomentAs)).length;
    final plan = isBusy ? null : () => _run(() => repository.planInterview(widget.id, widget.postId));
    return [
      ClubHeading(
        open.isNotEmpty
            ? '${open.length}명 중 $answered명이 답했어요'
            : hasSent
            ? '면접 시간을 모두 알렸어요'
            : '면접할 학생이 아직 없어요',
      ),
      ClubNote(
        '${interview.answerOpen ? '${whenText(interview.draft.answerUntil)}까지 답을 받아요.' : '답을 받는 때가 지났어요. 남은 학생의 시간은 직접 정할 수 있어요.'} ${interview.draft.place}',
      ),
      ClubButtons([
        if (waiting > 0 && interview.answerOpen)
          (
            '답 안 한 $waiting명에게 다시 알리기',
            isBusy
                ? null
                : () => _run(
                    () => repository.remindInterview(widget.id, widget.postId),
                    '답하지 않은 학생에게 알렸어요. 하루에 한 번만 보내요',
                  ),
          ),
        (hasSent ? '장소와 마감 고치기' : '면접 시간 고치기', openForm),
      ]),
      if (planned.isEmpty && open.isNotEmpty) ...[
        InterviewSlots(
          slots: interview.slots,
          isOff: (slot) => ableAt(slot) == 0,
          noteOf: (slot) => ableAt(slot) == 0 ? '없어요' : '${ableAt(slot)}명 돼요',
        ),
        const SizedBox(height: AppSpace.s12),
        AppButton(
          label: waiting > 0 && answered > 0 ? '답한 $answered명으로 시간표 짜기' : '시간표 짜기',
          onPressed: answered > 0 ? plan : null,
        ),
      ],
      if (left.isNotEmpty && (planned.isNotEmpty || hasSent || !interview.answerOpen)) ...[
        ClubHeading('시간을 못 정했어요', count: '${left.length}명'),
        for (final it in left)
          ClubTapRow(
            title: it.name,
            about: unplacedReason(it.interview),
            onTap: null,
            trailing: AppButton(
              label: '시간 정하기',
              neutral: true,
              compact: true,
              onPressed: isBusy ? null : () => _move(found, it),
            ),
          ),
      ],
      if (planned.isNotEmpty) ...[
        const ClubHeading('시간표'),
        const ClubNote('학생이 고른 시간에 맞춰 짰어요. 확정하기 전에는 학생에게 보이지 않아요.'),
        ..._timetable(
          interview,
          planned,
          (it) => ClubTapRow(
            lead: _Clock(it.interview.at!),
            title: it.name,
            about: [?it.major, ?gradeText(it.grade)].join(' · '),
            onTap: null,
            trailing: AppButton(
              label: '옮기기',
              neutral: true,
              compact: true,
              onPressed: isBusy ? null : () => _move(found, it),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s12),
        ClubPair([
          (label: '다시 짜기', selected: false, onPressed: plan),
          (label: '시간 확정하기', selected: true, onPressed: isBusy ? null : () => _confirm(planned.length, left.length)),
        ]),
      ],
    ];
  }

  /// 면접하는 단계: 시간 변경 요청, 시간표, 최종 결과 정하기.
  List<Widget> _meetStep(RecruitApplications found) {
    final interview = found.interview;
    final people = [
      for (final it in found.applications)
        if (isInterviewee(found.process, it) && it.interview.sent) it,
    ];
    if (interview == null || people.isEmpty) {
      return const [SizedBox(height: AppSpace.s16), ClubNote('면접 시간을 확정하면 여기에서 시간표를 보고 결과를 정해요.')];
    }
    final changes = people.where((it) => isChangeWaiting(it.interview)).toList();
    return [
      if (changes.isNotEmpty) ClubHeading('시간을 바꿔 달라고 했어요', count: '${changes.length}명'),
      for (final it in changes) ...[
        ClubTapRow(
          title: '${it.name} · ${interviewTime(it.interview.at!)}',
          about: it.interview.changeReason!,
          onTap: null,
        ),
        ClubButtons([
          (
            '그대로 두기',
            isBusy
                ? null
                : () => _run(
                    () => ref.read(clubOfficeRepositoryProvider).keepInterview(widget.id, widget.postId, it.id),
                    '그대로 두고 학생에게 알렸어요',
                  ),
          ),
          ('시간 옮기기', isBusy ? null : () => _move(found, it)),
        ]),
      ],
      const ClubHeading('시간표'),
      ClubNote('${interview.draft.place} · 이름을 누르면 지원서를 보고 메모할 수 있어요.'),
      ..._timetable(
        interview,
        people,
        (it) => ClubTapRow(
          lead: _Clock(it.interview.at!),
          title: it.name,
          about: it.memo.isEmpty ? '메모를 남겨 보세요' : it.memo,
          trailing: _decisionOf(it),
          onTap: () => _openApplication(it),
        ),
      ),
    ];
  }

  List<Widget> _timetable(
    RecruitInterview interview,
    List<RecruitApplication> people,
    Widget Function(RecruitApplication it) rowOf,
  ) => [
    for (final MapEntry(key: day, value: slots) in byDay(
      interview.slots.where((slot) => seatedAt(people, slot).isNotEmpty),
    ).entries) ...[
      Padding(
        padding: const EdgeInsets.only(top: AppSpace.s16),
        child: Text(day, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
      ),
      for (final slot in slots)
        for (final it in seatedAt(people, slot)) rowOf(it),
    ],
  ];
}

class _Clock extends StatelessWidget {
  const _Clock(this.at);

  final DateTime at;

  @override
  Widget build(BuildContext context) =>
      Text(clockText(at), style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold));
}
