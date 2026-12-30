import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../club_labels.dart';
import '../interview_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_form.dart';
import '../widgets/club_image_field.dart';
import '../widgets/club_parts.dart';
import '../widgets/day_field.dart';
import '../widgets/managed_club_view.dart';
import '../widgets/questions_field.dart';

/// 모집 글과 소식 쓰기. [postId]가 new면 [type]의 새 글이고, 아니면 그 글을 고친다.
class ClubPostPage extends ConsumerWidget {
  const ClubPostPage({super.key, required this.id, required this.postId, required this.type});

  final String id;
  final String postId;
  final ClubPostType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isNew = postId == 'new';
    final title = isNew ? (type == ClubPostType.recruit ? '모집 글 쓰기' : '소식 쓰기') : '글 고치기';
    final canSetPeriod = ref.watch(myClubsProvider).value?.gradeIn(id) != ClubGrade.staff;
    return ManagedClubView(
      id: id,
      title: title,
      builder: (club) {
        if (isNew && type == ClubPostType.recruit && !canSetPeriod) {
          return BackScaffold(
            title: title,
            body: const MessageView(
              scene: SolidScene.lost,
              title: '모집 글은 회장과 부회장이 쓸 수 있어요',
              message: '올라온 모집 글의 내용은 함께 고칠 수 있어요.',
            ),
          );
        }
        if (isNew) return _PostForm(club: club, type: type, canSetPeriod: canSetPeriod);
        final post = club.posts.where((it) => it.id == postId).firstOrNull;
        if (post == null) {
          return BackScaffold(
            title: title,
            body: const MessageView(scene: SolidScene.lost, message: '글을 찾지 못했어요. 이미 지웠을 수 있어요.'),
          );
        }
        if (post.applyType != ClubApplyType.inApp) {
          return _PostForm(club: club, type: post.type, initial: post, canSetPeriod: canSetPeriod);
        }
        // 이미 지원한 학생이 있으면 지원 방법과 질문을 바꿀 수 없어 먼저 본다
        final applications = recruitApplicationsProvider((clubId: id, id: postId));
        final async = ref.watch(applications);
        if (async.value case final found?) {
          return _PostForm(
            club: club,
            type: post.type,
            initial: post,
            locked: found.total > 0,
            selecting: isSelecting(found),
            canSetPeriod: canSetPeriod,
          );
        }
        return BackScaffold(
          title: title,
          body: async.hasError && !async.isLoading
              ? MessageView.error(async.error!, title: '모집 글을 불러오지 못했어요', onRetry: () => ref.invalidate(applications))
              : const SkeletonForm(),
        );
      },
    );
  }
}

class _PostForm extends ConsumerStatefulWidget {
  const _PostForm({
    required this.club,
    required this.type,
    this.initial,
    this.locked = false,
    this.selecting = false,
    required this.canSetPeriod,
  });

  final Club club;
  final ClubPostType type;
  final ClubPost? initial;

  /// 이미 지원한 학생이 있어 지원 방법과 질문을 바꿀 수 없다.
  final bool locked;

  /// 뽑기 시작해서 뽑는 방식을 바꿀 수 없다.
  final bool selecting;

  /// 모집 기간은 회장과 부회장만 바꾼다.
  final bool canSetPeriod;

  @override
  ConsumerState<_PostForm> createState() => _PostFormState();
}

class _PostFormState extends ConsumerState<_PostForm>
    with KeepsDraft<_PostForm, Map<String, Object?>>, ClubDraft<_PostForm> {
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _content = TextEditingController(text: widget.initial?.content);
  late final _target = TextEditingController(text: widget.initial?.target);
  // 세종캠퍼스로 받는 글에는 서버가 넣은 안내가 들어 있다
  late final _applyMethod = TextEditingController(
    text: widget.initial?.applyType == ClubApplyType.inApp ? '' : widget.initial?.applyMethod,
  );
  late final _linkUrl = TextEditingController(text: widget.initial?.linkUrl);
  late final _image = ClubImageController(widget.initial?.image);
  late DateTime? _startsOn = widget.initial?.startsOn ?? (_isRecruit ? _today() : null);
  late DateTime? _endsOn = widget.initial?.endsOn;
  late String _startsTime = widget.initial?.recruit?.startsTime ?? '00:00';
  late String _endsTime = widget.initial?.recruit?.endsTime ?? '23:59';
  late bool _always = _isRecruit && widget.initial != null && widget.initial!.endsOn == null;
  late ClubApplyType _applyType = widget.initial?.applyType ?? ClubApplyType.inApp;
  late RecruitProcess _process = widget.initial?.process ?? RecruitProcess.document;
  late List<QuestionDraft> _questions = [...?widget.initial?.questions.map(QuestionDraft.of)];

  bool get _isRecruit => widget.type == ClubPostType.recruit;

  /// 모집 기간을 볼 수만 있는지.
  bool get _isPeriodFixed => _isRecruit && !widget.canSetPeriod;

  static DateTime _today() {
    final now = seoulNow();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _image.addListener(redraw);
  }

  @override
  String get draftName => 'club-post ${widget.club.basics.id} ${widget.initial?.id ?? widget.type.name}';

  @override
  Map<String, Object?> get draft => {
    'title': _title.text,
    'content': _content.text,
    'target': _target.text,
    'applyMethod': _applyMethod.text,
    'linkUrl': _linkUrl.text,
    'startsOn': _startsOn?.toIso8601String(),
    'endsOn': _endsOn?.toIso8601String(),
    'startsTime': _startsTime,
    'endsTime': _endsTime,
    'always': _always,
    'applyType': _applyType.name,
    'process': _process.name,
    'questions': [for (final question in _questions) question.toJson()],
    'image': [_image.current?.id, _image.picked?.name],
  };

  // 새로 고른 포스터는 기기의 파일이라 남기지 않는다
  @override
  set draft(Map<String, Object?> kept) {
    for (final (field, key) in [
      (_title, 'title'),
      (_content, 'content'),
      (_target, 'target'),
      (_applyMethod, 'applyMethod'),
      (_linkUrl, 'linkUrl'),
    ]) {
      field.text = kept[key]! as String;
    }
    _startsOn = DateTime.tryParse(kept['startsOn'] as String? ?? '');
    _endsOn = DateTime.tryParse(kept['endsOn'] as String? ?? '');
    _startsTime = kept['startsTime'] as String? ?? _startsTime;
    _endsTime = kept['endsTime'] as String? ?? _endsTime;
    _always = kept['always']! as bool;
    _applyType = ClubApplyType.values.byName(kept['applyType']! as String);
    _process = RecruitProcess.values.byName(kept['process']! as String);
    _questions = [for (final json in kept['questions']! as List) QuestionDraft.fromJson(json as Map<String, Object?>)];
  }

  @override
  void dispose() {
    for (final controller in <ChangeNotifier>[_title, _content, _target, _applyMethod, _linkUrl, _image]) {
      controller.dispose();
    }
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  bool get _byLink => _isRecruit && _applyType == ClubApplyType.link;

  /// 보낼 링크. 링크를 쓰지 않는 방법이면 비운다.
  String get _link => !_isRecruit || _byLink ? _linkUrl.text.trim() : '';

  bool get _isReady {
    if (_title.text.trim().isEmpty || _isLinkWrong) return false;
    if (!_isRecruit) return _content.text.trim().isNotEmpty;
    final isApplicable = switch (_applyType) {
      ClubApplyType.inApp => _questions.every((it) => it.isReady),
      ClubApplyType.link => _link.isNotEmpty,
      ClubApplyType.text => _applyMethod.text.trim().isNotEmpty,
    };
    return _startsOn != null && (_always || _endsOn != null) && !_isEndWrong && isApplicable;
  }

  bool get _isEndWrong {
    final startsOn = _startsOn, endsOn = _endsOn;
    if (!_isRecruit || _always || startsOn == null || endsOn == null) return false;
    return daysLeft(endsOn, startsOn) <= 0 && _endsTime.compareTo(_startsTime) <= 0;
  }

  bool get _isLinkWrong => _link.isNotEmpty && !_link.startsWith('https://');

  Future<String?> _send() async {
    final id = widget.club.basics.id, repository = ref.read(clubRepositoryProvider);
    final imageId = await _image.resolve((image) => repository.uploadPostImage(image.name, image.bytes));
    final isInApp = _isRecruit && _applyType == ClubApplyType.inApp;
    // 적어 두었던 글에 그사이 바뀐 기간이 남아 있을 수 있어, 바꿀 수 없으면 저장된 기간을 보낸다
    final saved = _isPeriodFixed ? widget.initial?.recruit : null;
    await repository.savePost(
      id,
      widget.initial?.id,
      ClubPostDraft(
        type: widget.type,
        title: _title.text.trim(),
        content: _content.text.trim(),
        startsOn: saved == null ? _startsOn : saved.startsOn,
        endsOn: saved == null ? (_always ? null : _endsOn) : saved.endsOn,
        startsTime: saved == null ? (_isRecruit ? _startsTime : null) : saved.startsTime,
        endsTime: saved == null ? (_isRecruit && !_always ? _endsTime : null) : saved.endsTime,
        target: _isRecruit ? _target.text.trim() : '',
        applyMethod: _isRecruit && !isInApp ? _applyMethod.text.trim() : '',
        linkUrl: _link,
        imageId: imageId,
        applyType: _isRecruit ? _applyType : null,
        process: isInApp ? _process : null,
        questions: isInApp ? [for (final question in _questions) question.toQuestion()] : const [],
      ),
    );
    refreshClub(ref, id);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.initial == null;
    return ClubForm(
      title: '${_isRecruit ? '모집 글' : '소식'} ${isNew ? '쓰기' : '고치기'}',
      submitLabel: !isNew ? '고친 글 저장하기' : (_isRecruit ? '모집 글 올리기' : '소식 올리기'),
      doneMessage: isNew ? '글을 올렸어요' : '글을 고쳤어요',
      isDirty: isDirty,
      isReady: _isReady,
      onSubmit: _send,
      children: [
        ClubNote('${widget.club.basics.name} 이름으로 올라가고 누구나 볼 수 있어요.'),
        AppTextField(label: '제목', controller: _title, maxLength: 60, onChanged: redraw),
        if (_isPeriodFixed) ...[
          ClubNote('모집 기간: ${recruitPeriod(widget.initial!.recruit!)}\n모집 기간은 회장과 부회장이 바꿀 수 있어요.'),
        ] else
          ..._periodFields(),
        if (_isRecruit) ..._recruitFields(),
        if (!_isRecruit || _byLink)
          AppTextField(
            label: _isRecruit ? '지원 링크' : '링크 (없어도 돼요)',
            hint: 'https://',
            controller: _linkUrl,
            maxLength: 500,
            keyboardType: TextInputType.url,
            onChanged: redraw,
          ),
        if (_isLinkWrong) const ClubFieldError('https://로 시작하는 주소를 적어 주세요.'),
        ClubTextArea(
          label: _isRecruit ? '내용 (없어도 돼요)' : '내용',
          controller: _content,
          maxLength: 3000,
          lines: 6,
          onChanged: redraw,
        ),
        ClubImageField(label: '포스터', controller: _image),
      ],
    );
  }

  List<Widget> _periodFields() => [
    DayField(
      label: _isRecruit ? '시작하는 날' : '열리는 날 (없어도 돼요)',
      day: _startsOn,
      onChanged: (day) => setState(() {
        _startsOn = day;
        // 끝나는 날이 앞서게 되면 다시 고르게 비운다
        if (day != null && (_endsOn?.isBefore(day) ?? false)) _endsOn = null;
      }),
      clearable: !_isRecruit,
    ),
    if (_isRecruit)
      ClockField(label: '시작하는 시각', time: _startsTime, onChanged: (time) => setState(() => _startsTime = time)),
    if (!_always)
      DayField(
        label: _isRecruit ? '끝나는 날' : '끝나는 날 (없어도 돼요)',
        day: _endsOn,
        // 시작하는 날보다 앞은 고를 수 없다
        firstDay: _startsOn,
        onChanged: (day) => setState(() => _endsOn = day),
        clearable: !_isRecruit,
      ),
    if (_isRecruit && !_always)
      ClockField(label: '끝나는 시각', time: _endsTime, onChanged: (time) => setState(() => _endsTime = time)),
    if (_isEndWrong) const ClubFieldError('끝나는 때를 시작하는 때보다 늦게 골라 주세요.'),
  ];

  List<Widget> _recruitFields() => [
    if (!_isPeriodFixed)
      AppSwitchRow(
        label: '언제든 지원할 수 있어요',
        description: '끄고 끝나는 날을 고르면 마감을 알려 드려요',
        padding: EdgeInsets.zero,
        value: _always,
        onChanged: (always) => setState(() => _always = always),
      ),
    AppTextField(label: '대상 (없어도 돼요)', hint: '세종대 재학생 누구나', controller: _target, maxLength: 100, onChanged: redraw),
    ClubLocked(
      locked: widget.locked,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('지원을 어떻게 받을까요?', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
          for (final type in ClubApplyType.values)
            ClubChoice(
              label: type.label,
              about: type.about,
              selected: type == _applyType,
              onTap: () => setState(() => _applyType = type),
            ),
        ],
      ),
    ),
    if (widget.locked) const ClubNote('이미 지원한 학생이 있어서 지원 방법과 질문은 바꿀 수 없어요.'),
    if (_applyType == ClubApplyType.inApp) ...[
      ClubLocked(
        locked: widget.selecting,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('어떻게 뽑을까요?', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
            for (final process in RecruitProcess.values)
              ClubChoice(
                label: process.label,
                about: process.about,
                selected: process == _process,
                onTap: () => setState(() => _process = process),
              ),
          ],
        ),
      ),
      ClubNote(widget.selecting ? '이미 결과를 보냈거나 면접 시간을 열어서 뽑는 방식은 바꿀 수 없어요.' : '첫 결과를 보내거나 면접 시간을 열기 전까지 바꿀 수 있어요.'),
      ClubLocked(
        locked: widget.locked,
        child: QuestionsField(questions: _questions, isLocked: widget.locked, onChanged: redraw),
      ),
    ] else
      ClubTextArea(
        label: _byLink ? '지원 방법 (없어도 돼요)' : '지원 방법',
        hint: _byLink ? '구글폼을 내면 문자로 알려 드려요' : '학생회관 동아리방으로 와 주세요',
        controller: _applyMethod,
        maxLength: 300,
        lines: 3,
        onChanged: redraw,
      ),
  ];
}
