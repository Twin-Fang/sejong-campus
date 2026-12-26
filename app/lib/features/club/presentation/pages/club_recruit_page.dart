import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_form.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/recruit_answers.dart';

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
    return BackScaffold(
      title: '지원하기',
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(recruitFormProvider(_key).future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpace.s20),
          children: [
            ...recruitHead(context, form),
            Semantics(liveRegion: true, child: ClubHeading(_stateOf(form), isHot: isAccepted)),
            if (isAccepted) ...[
              ClubNote('이제 ${form.clubName} 부원이에요. 공지와 행사를 확인해 보세요.'),
              ClubButtons([('동아리 보기', () => context.push('/clubs/${widget.id}'))]),
            ] else if (application != null)
              ClubNote(
                '${didAgo(application.submittedAt, '지원했어요.')}${application.result == null ? ' 결과가 나오면 알려 드려요.' : ''}',
              ),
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
              ]),
            ],
          ],
        ),
      ),
    );
  }

  String _stateOf(RecruitForm form) {
    if (form.application case final application?) return resultLabel(application.result);
    if (form.joined) return '이미 이 동아리의 부원이에요';
    return form.recruit.status == RecruitStatus.upcoming
        ? '${monthDay(form.recruit.startsOn)}부터 지원할 수 있어요'
        : '모집이 끝났어요';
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
  ClubNote('${form.clubName} · ${recruitPeriod(form.recruit.startsOn, form.recruit.endsOn)}'),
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
  late final Map<String, List<String>> _before = widget.form.application?.answers ?? const {};
  late final Map<String, TextEditingController> _written = {
    for (final question in widget.form.questions)
      if (!question.kind.isChoice) question.id: TextEditingController(text: _before[question.id]?.firstOrNull),
  };
  late Map<String, List<String>> _chosen = {
    for (final question in widget.form.questions)
      if (question.kind.isChoice) question.id: _before[question.id] ?? const [],
  };

  Map<String, List<String>> get _answers => {
    for (final question in widget.form.questions)
      question.id: question.kind.isChoice
          ? _chosen[question.id]!
          : [if (_written[question.id]!.text.trim() case final text when text.isNotEmpty) text],
  };

  @override
  String get draftName => 'club-recruit ${widget.itemKey.id}';

  @override
  Map<String, Object?> get draft => _answers;

  @override
  set draft(Map<String, Object?> kept) {
    // 그 사이에 질문이 바뀌었으면 남아 있는 질문의 답만 되살린다
    for (final MapEntry(:key, :value) in _written.entries) {
      value.text = (kept[key] as List<String>?)?.firstOrNull ?? value.text;
    }
    _chosen = {for (final MapEntry(:key, :value) in _chosen.entries) key: kept[key] as List<String>? ?? value};
  }

  @override
  void dispose() {
    for (final field in _written.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<String?> _send() async {
    final (:clubId, :id) = widget.itemKey;
    final edits = widget.form.application != null;
    await ref.read(clubOfficeRepositoryProvider).sendForm(clubId, id, _answers, edits: edits);
    ref.invalidate(myClubWorkProvider);
    // 새로 받은 뒤에 옮겨 가야 빈 지원서가 다시 비치지 않는다. 받지 못해도 지원은 끝났다
    await ref.refresh(recruitFormProvider(widget.itemKey).future).then((_) {}, onError: (_) {});
    return edits ? null : '/clubs/$clubId/recruits/$id';
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.form, answers = _answers;
    final edits = form.application != null;
    return ClubForm(
      title: edits ? '지원서 고치기' : '지원하기',
      submitLabel: edits ? '고친 지원서 저장하기' : '지원하기',
      doneMessage: edits ? '지원서를 고쳤어요' : '지원했어요',
      isDirty: isDirty,
      isReady: form.questions.every((it) => !it.required || answers[it.id]!.isNotEmpty),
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
        for (final question in form.questions) _question(question),
      ],
    );
  }

  Widget _question(RecruitQuestion question) {
    final label = question.required ? question.content : '${question.content} (답하지 않아도 돼요)';
    final field = _written[question.id];
    if (field != null) {
      return question.kind == RecruitQuestionKind.shortText
          ? AppTextField(label: keepWords(label), controller: field, maxLength: 100, onChanged: redraw)
          : ClubTextArea(label: keepWords(label), controller: field, maxLength: 1000, onChanged: redraw);
    }
    final many = question.kind == RecruitQuestionKind.multipleChoice, chosen = _chosen[question.id]!;
    void toggle(String option) {
      final isChosen = chosen.contains(option);
      // 꼭 답하지 않아도 되면 고른 것을 다시 눌러 풀 수 있다
      final next = isChosen
          ? many || !question.required
                ? [...chosen.where((it) => it != option)]
                : chosen
          : many
          ? [...chosen, option]
          : [option];
      setState(() => _chosen = {..._chosen, question.id: next});
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          keepWords([label, if (many) '여러 개 고를 수 있어요' else if (!question.required) '하나만 고를 수 있어요'].join(' · ')),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold),
        ),
        for (final option in question.options)
          ClubChoice(label: option, many: many, selected: chosen.contains(option), onTap: () => toggle(option)),
      ],
    );
  }
}
