import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/answers_draft.dart';
import '../widgets/club_form.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/my_interview.dart';
import '../widgets/recruit_answers.dart';
import '../widgets/recruit_steps.dart';

/// 동아리에 지원하고, 낸 지원서와 결과를 본다.
class ClubRecruitPage extends ConsumerStatefulWidget {
  const ClubRecruitPage({super.key, required this.id, required this.postId});

  final String id;
  final String postId;

  @override
  ConsumerState<ClubRecruitPage> createState() => _ClubRecruitPageState();
}

class _ClubRecruitPageState extends ConsumerState<ClubRecruitPage> with OneRequest {
  late final ClubItemKey _key = (clubId: widget.id, id: widget.postId);

  Future<void> _cancel() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '지원을 취소할까요?',
      message: '낸 지원서를 지워요. 모집이 끝나기 전에는 다시 지원할 수 있어요.',
      confirmLabel: '취소하기',
    );
    if (!confirmed) return;
    final repository = ref.read(clubOfficeRepositoryProvider);
    if (!await send(() => repository.cancelForm(widget.id, widget.postId)) || !mounted) return;
    showNotice(context, '지원을 취소했어요');
    ref.invalidate(recruitFormProvider(_key));
    ref.invalidate(myClubWorkProvider);
  }

  Future<void> _withdraw() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '지원을 포기할까요?',
      message: '포기하면 되돌릴 수 없고, 이 모집에 다시 지원할 수 없어요. 동아리에는 포기했다고 알려요.',
      confirmLabel: '포기하기',
    );
    if (!confirmed) return;
    final repository = ref.read(clubOfficeRepositoryProvider);
    if (!await send(() => repository.withdrawForm(widget.id, widget.postId)) || !mounted) return;
    showNotice(context, '지원을 포기했어요');
    ref.invalidate(recruitFormProvider(_key));
    ref.invalidate(myClubWorkProvider);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(recruitFormProvider(_key));
    if (async.value case final form?) {
      return form.canApply ? RecruitFormView(itemKey: _key, form: form) : _sent(form);
    }
    final error = async.isLoading ? null : async.error;
    return BackScaffold(
      title: '지원하기',
      body: error == null
          ? const SkeletonForm()
          : error is AppException && const {400, 404}.contains(error.statusCode)
          ? MessageView(scene: SolidScene.lost, title: '모집 글을 찾지 못했어요', message: error.message)
          : MessageView.error(
              error,
              title: '모집 글을 불러오지 못했어요',
              onRetry: () => ref.invalidate(recruitFormProvider(_key)),
            ),
    );
  }

  /// 이미 냈거나 지금은 낼 수 없을 때.
  Widget _sent(RecruitForm form) {
    final application = form.application;
    final isAccepted = application?.result == RecruitDecision.accepted;
    final isWaiting = application != null && application.result == null && !application.withdrawn;
    final isInterviewing = isWaiting && (application.documentPassed || application.schedule != null);
    final message = application == null || application.withdrawn ? null : application.message;
    return BackScaffold(
      title: '지원하기',
      body: AppRefreshView.list(
        onRefresh: () => ref.refresh(recruitFormProvider(_key).future).then((_) {}, onError: (_) {}),
        padding: const EdgeInsets.all(AppSpace.s20),
        children: [
          ...recruitHead(context, form),
          if (application != null && !application.withdrawn)
            RecruitSteps(process: form.process, current: _stepOf(form.process, application)),
          if (isInterviewing)
            MyInterview(
              key: ValueKey('${application.interview.sent} ${application.interview.available}'),
              itemKey: _key,
              application: application,
            )
          else
            Semantics(liveRegion: true, child: ClubHeading(_stateOf(form), isHot: isAccepted)),
          if (isAccepted) ...[
            ClubNote('이제 ${form.clubName} 부원이에요. 공지와 행사를 확인해 보세요.'),
            ClubButtons([('동아리 보기', () => context.push('/clubs/${widget.id}'))]),
          ] else if (application != null && !isInterviewing && !application.withdrawn)
            ClubNote(
              '${didAgo(application.submittedAt, '지원했어요.')}${application.result == null ? ' 결과가 나오면 알려 드려요.' : ''}',
            ),
          if (message != null) ...[
            const ClubHeading('동아리가 보낸 말'),
            Text(keepWords(message), style: Theme.of(context).textTheme.bodyLarge),
          ],
          if (application != null) ...[
            ...applicantInfo(form),
            const ClubHeading('내가 쓴 답'),
            if (form.questions.isEmpty) const ClubNote('따로 답할 질문이 없었어요.'),
            RecruitAnswers([
              for (final question in form.questions)
                (question: question, values: application.answers[question.id] ?? const []),
            ]),
            ClubButtons([
              if (application.canEdit && form.questions.isNotEmpty)
                ('지원서 고치기', () => context.push('/clubs/${widget.id}/recruits/${widget.postId}/edit')),
              if (application.canCancel) ('지원 취소하기', isBusy ? null : _cancel),
              if (application.canWithdraw) ('지원 포기하기', isBusy ? null : _withdraw),
            ]),
          ],
        ],
      ),
    );
  }

  int _stepOf(RecruitProcess process, MyApplication application) {
    if (application.result case final result?) {
      final isDone =
          result == RecruitDecision.accepted || application.documentPassed || process == RecruitProcess.interview;
      return isDone ? process.steps.length : 0;
    }
    if (!application.documentPassed && application.schedule == null) return 0;
    return application.interview.sent ? 2 : 1;
  }

  String _stateOf(RecruitForm form) {
    if (form.application case final application?) {
      if (application.withdrawn) return '지원을 포기했어요';
      final isDocumentRejected =
          application.result == RecruitDecision.rejected &&
          form.process == RecruitProcess.documentInterview &&
          !application.documentPassed;
      return isDocumentRejected ? '아쉽지만 면접을 함께하지 못해요' : resultLabel(application.result);
    }
    if (form.joined) return '이미 이 동아리의 부원이에요';
    return form.recruit.status == RecruitStatus.upcoming ? '${recruitStart(form.recruit)}부터 지원할 수 있어요' : '모집이 끝났어요';
  }
}

/// 낸 지원서를 고친다.
class ClubRecruitEditPage extends ConsumerWidget {
  const ClubRecruitEditPage({super.key, required this.id, required this.postId});

  final String id;
  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ClubItemKey key = (clubId: id, id: postId);
    final async = ref.watch(recruitFormProvider(key));
    if (async.value case final form? when form.application?.canEdit ?? false) {
      return RecruitFormView(itemKey: key, form: form);
    }
    final error = async.isLoading ? null : async.error;
    return BackScaffold(
      title: '지원서 고치기',
      body: error != null
          ? MessageView.error(error, title: '지원서를 불러오지 못했어요', onRetry: () => ref.invalidate(recruitFormProvider(key)))
          : async.hasValue
          ? const MessageView(message: '지금은 지원서를 고칠 수 없어요. 앞 화면에서 결과를 확인해 주세요.')
          : const SkeletonForm(),
    );
  }
}

List<Widget> recruitHead(BuildContext context, RecruitForm form) => [
  Semantics(header: true, child: Text(keepWords(form.title), style: Theme.of(context).textTheme.headlineMedium)),
  ClubNote('${form.clubName} · ${recruitPeriod(form.recruit)}'),
];

List<Widget> applicantInfo(RecruitForm form) => [
  const ClubHeading('내 정보'),
  const ClubNote('지원하면 운영진에게 이 정보와 답이 함께 보여요.'),
  ClubFact('학번', form.applicant.studentId),
  ClubFact('이름', form.applicant.name),
  ClubFact('학과', form.applicant.major),
  ClubFact('학년', gradeText(form.applicant.grade)),
];

/// 지원서를 쓰거나 고친다.
class RecruitFormView extends ConsumerStatefulWidget {
  const RecruitFormView({super.key, required this.itemKey, required this.form});

  final ClubItemKey itemKey;
  final RecruitForm form;

  @override
  ConsumerState<RecruitFormView> createState() => _RecruitFormViewState();
}

class _RecruitFormViewState extends ConsumerState<RecruitFormView>
    with KeepsDraft<RecruitFormView, Map<String, Object?>>, ClubDraft<RecruitFormView> {
  late final _answers = AnswersDraft(widget.form.questions, widget.form.application?.answers ?? const {});

  @override
  String get draftName => 'club-recruit ${widget.itemKey.id}';

  @override
  Map<String, Object?> get draft => _answers.values;

  @override
  set draft(Map<String, Object?> kept) => _answers.restore(kept);

  @override
  void dispose() {
    _answers.dispose();
    super.dispose();
  }

  Future<String?> _send() async {
    final (:clubId, :id) = widget.itemKey;
    final edits = widget.form.application != null;
    await ref.read(clubOfficeRepositoryProvider).sendForm(clubId, id, _answers.values, edits: edits);
    ref.invalidate(myClubWorkProvider);
    // 새로 받은 뒤에 옮겨 가야 빈 지원서가 다시 비치지 않는다. 받지 못해도 지원은 끝났다
    await ref.refresh(recruitFormProvider(widget.itemKey).future).then((_) {}, onError: (_) {});
    return edits ? null : '/clubs/$clubId/recruits/$id';
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.form;
    final edits = form.application != null;
    return ClubForm(
      title: edits ? '지원서 고치기' : '지원하기',
      submitLabel: edits ? '고친 지원서 저장하기' : '지원하기',
      doneMessage: edits ? '지원서를 고쳤어요' : '지원했어요',
      isDirty: isDirty,
      isReady: _answers.missing == 0,
      leaveTitle: edits ? '저장하지 않고 나갈까요?' : '지원하지 않고 나갈까요?',
      leaveMessage: edits ? '고친 답이 사라져요.' : '적은 답이 사라져요.',
      onSubmit: _send,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...recruitHead(context, form),
            ...applicantInfo(form),
            ClubHeading(form.questions.isEmpty ? '지원하기' : '질문'),
            if (form.questions.isEmpty) const ClubNote('따로 답할 질문이 없어요. 바로 지원할 수 있어요.'),
          ],
        ),
        for (final question in form.questions) AnswerField(question: question, answers: _answers, onChanged: redraw),
      ],
    );
  }
}
