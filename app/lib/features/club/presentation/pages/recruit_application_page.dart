import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../club_labels.dart';
import '../interview_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/recruit_answers.dart';

/// 지원서 하나: 답을 읽고 합격인지 정한다.
class RecruitApplicationPage extends ConsumerStatefulWidget {
  const RecruitApplicationPage({super.key, required this.id, required this.postId, required this.applicationId});

  final String id;
  final String postId;
  final String applicationId;

  @override
  ConsumerState<RecruitApplicationPage> createState() => _RecruitApplicationPageState();
}

class _RecruitApplicationPageState extends ConsumerState<RecruitApplicationPage> with OneRequest {
  late final _provider = recruitApplicationProvider((
    clubId: widget.id,
    postId: widget.postId,
    id: widget.applicationId,
  ));

  void _refresh() {
    ref.invalidate(_provider);
    ref.invalidate(recruitApplicationsProvider((clubId: widget.id, id: widget.postId)));
    ref.invalidate(clubManageTasksProvider(widget.id));
  }

  /// 고른 것을 다시 누르면 정하기 전으로 돌아간다.
  Future<void> _decide(RecruitDecision next, RecruitDecision? now) async {
    final repository = ref.read(clubOfficeRepositoryProvider);
    final decision = next == now ? null : next;
    if (await send(() => repository.decide(widget.id, widget.postId, widget.applicationId, decision))) _refresh();
  }

  Future<void> _saveMemo(String memo) async {
    final repository = ref.read(clubOfficeRepositoryProvider);
    if (!await send(() => repository.changeMemo(widget.id, widget.postId, widget.applicationId, memo)) || !mounted) {
      return;
    }
    showNotice(context, memo.isEmpty ? '메모를 지웠어요' : '메모를 저장했어요');
    _refresh();
  }

  /// 같은 단계의 앞뒤 지원자. 면접 시간을 알렸으면 시간 순서다.
  List<Widget> _neighbors(RecruitApplication application) {
    final all = ref.watch(recruitApplicationsProvider((clubId: widget.id, id: widget.postId))).value;
    if (all == null) return const [];
    final document = isDocument(all.process, application);
    final peers = all.applications.where((it) => isActive(it) && isDocument(all.process, it) == document).toList();
    if (peers.every((it) => it.interview.sent)) {
      peers.sort((a, b) => a.interview.at!.compareTo(b.interview.at!));
    }
    final index = peers.indexWhere((it) => it.id == application.id);
    if (index < 0) return const [];
    void open(RecruitApplication it) =>
        context.pushReplacement('/clubs/${widget.id}/manage/recruits/${widget.postId}/${it.id}');
    return [
      ClubButtons([
        if (index > 0) ('이전 ${peers[index - 1].name}', () => open(peers[index - 1])),
        if (index < peers.length - 1) ('다음 ${peers[index + 1].name}', () => open(peers[index + 1])),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '지원서', what: '지원서를', provider: _provider, builder: _content);

  List<Widget> _content(RecruitApplication application, MyClubs mine) {
    final decision = application.decision, resultSentAt = application.resultSentAt;
    return [
      Semantics(
        header: true,
        child: Text(keepWords(application.name), style: Theme.of(context).textTheme.headlineMedium),
      ),
      ClubNote(
        [
          application.studentId,
          ?application.major,
          ?gradeText(application.grade),
          '${whenText(application.submittedAt)}에 지원했어요',
        ].join(' · '),
      ),
      if (application.interview.at case final at?)
        ClubNote('면접 ${interviewTime(at)}${application.interview.sent ? '' : ' · 알리기 전이에요'}'),
      ..._neighbors(application),
      const ClubHeading('답'),
      if (application.answers.isEmpty) const ClubNote('질문 없이 받은 지원서예요.'),
      RecruitAnswers(application.answers),
      ClubHeading(application.withdrawn ? '지원을 포기했어요' : decision?.label ?? '합격인지 정해 주세요'),
      if (application.withdrawn)
        const ClubNote('학생이 지원을 포기해서 결과를 보내지 않아요.')
      else if (resultSentAt != null)
        ClubNote('${whenText(resultSentAt)}에 결과를 보냈어요.')
      else ...[
        const ClubNote('결과를 보내기 전까지 바꿀 수 있고, 지원한 학생에게는 보이지 않아요. 고른 것을 다시 누르면 정하기 전으로 돌아가요.'),
        ClubPair([
          for (final it in const [RecruitDecision.rejected, RecruitDecision.accepted])
            (label: it.label, selected: it == decision, onPressed: isBusy ? null : () => _decide(it, decision)),
        ]),
      ],
      const ClubHeading('메모'),
      const SizedBox(height: AppSpace.s8),
      _Memo(id: application.id, memo: application.memo, onSave: isBusy ? null : _saveMemo),
    ];
  }
}

class _Memo extends ConsumerStatefulWidget {
  const _Memo({required this.id, required this.memo, required this.onSave});

  final String id;
  final String memo;
  final ValueChanged<String>? onSave;

  @override
  ConsumerState<_Memo> createState() => _MemoState();
}

class _MemoState extends ConsumerState<_Memo> with KeepsDraft<_Memo, String> {
  late final _text = TextEditingController(text: widget.memo);

  @override
  String get draftName => 'club-memo ${widget.id}';

  @override
  String get draft => _text.text;

  @override
  set draft(String kept) => _text.text = kept;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _text.text.trim(), onSave = widget.onSave;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClubTextArea(
          label: '지원한 학생에게는 보이지 않아요',
          controller: _text,
          maxLength: 1000,
          lines: 3,
          onChanged: (_) => setState(() {}),
        ),
        ClubButtons([('메모 저장하기', onSave == null || text == widget.memo ? null : () => onSave(text))]),
      ],
    );
  }
}
