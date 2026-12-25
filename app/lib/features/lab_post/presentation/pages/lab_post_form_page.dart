import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../campus_guide/domain/entities/professor.dart';
import '../../../campus_guide/presentation/providers/campus_guide_data_providers.dart';
import '../../../club/presentation/widgets/day_field.dart';
import '../../../community/domain/entities/attachment.dart';
import '../../../community/domain/entities/post.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/providers/community_data_providers.dart';
import '../../../community/presentation/widgets/attachment_field.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/display_picker.dart';
import '../../../community/presentation/widgets/pending_view.dart';
import '../../../community/presentation/widgets/write_buttons.dart';
import '../../../market/presentation/widgets/form_fields.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/lab_post.dart';
import '../../lab_post_providers.dart';
import '../lab_post_labels.dart';
import '../providers/lab_post_data_providers.dart';
import '../widgets/lab_picker.dart';

// 서버 LabPostRequest의 @Size와 맞춘다
const _maxTitle = 100;
const _maxField = 200;
const _maxApplyMethod = 500;
const _maxContent = 10000;

String _titleOf({required bool edits}) => edits ? '연구실 글 고치기' : '연구실 글쓰기';

/// 연구실 모집 글쓰기와 고치기. [postId]를 주면 고친다. [labId]를 주면 그 연구실을 고른 채로 시작한다.
class LabPostFormPage extends ConsumerWidget {
  const LabPostFormPage({super.key, this.postId, this.labId});

  final String? postId;
  final String? labId;

  Widget _frame(Widget body) => BackScaffold(
    title: _titleOf(edits: postId != null),
    body: body,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) => CommunityGate(
    failed: '연구실 모집을 불러오지 못했어요',
    frame: _frame,
    builder: (me) => switch (postId) {
      null => _Form(me: me, labId: labId),
      final id => _edit(ref, me, id),
    },
  );

  Widget _edit(WidgetRef ref, Me me, String id) {
    final provider = labPostProvider(id);
    final async = ref.watch(provider);
    final detail = async.value;
    if (detail == null) {
      if (async.error case AppException(statusCode: 404 || 400) when !async.isLoading) {
        return _frame(const MessageView(scene: SolidScene.lost, title: '글을 찾지 못했어요', message: '지웠거나 볼 수 없는 글이에요.'));
      }
      return _frame(PendingView(async: async, failed: '글을 불러오지 못했어요', onRetry: () => ref.invalidate(provider)));
    }
    return detail.mine
        ? _Form(me: me, detail: detail)
        : _frame(const MessageView(scene: SolidScene.lost, message: '내가 쓴 글만 고칠 수 있어요'));
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.me, this.detail, this.labId});

  final Me me;
  final LabPostDetail? detail;
  final String? labId;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

typedef _Draft = ({
  PickedLab? lab,
  LabPostType type,
  String field,
  String title,
  Set<LabTarget> targets,
  DateTime? startsOn,
  DateTime? endsOn,
  String applyMethod,
  String content,
  List<Attachment> files,
  AuthorDisplay display,
});

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  late final _old = widget.detail?.post;
  late final _field = TextEditingController(text: _old?.researchField);
  late final _title = TextEditingController(text: _old?.title);
  late final _applyMethod = TextEditingController(text: widget.detail?.applyMethod);
  late final _content = TextEditingController(text: widget.detail?.content);
  late PickedLab? _lab = _old == null
      ? null
      : (id: _old.professorId, name: _old.professorName, departments: _old.departments);
  late LabPostType _type = _old?.type ?? LabPostType.recruit;
  late Set<LabTarget> _targets = {...?_old?.targets};
  late DateTime? _startsOn = _old?.startsOn;
  late DateTime? _endsOn = _old?.endsOn;
  late List<Attachment> _files = widget.detail?.files ?? const [];
  var _display = AuthorDisplay.partial;
  var _uploading = false;
  var _sending = false;

  @override
  String get draftName => '연구실 글 ${_old?.id}';

  @override
  _Draft get draft => (
    lab: _lab,
    type: _type,
    field: _field.text,
    title: _title.text,
    targets: _targets,
    startsOn: _startsOn,
    endsOn: _endsOn,
    applyMethod: _applyMethod.text,
    content: _content.text,
    files: _files,
    display: _display,
  );

  @override
  set draft(_Draft kept) {
    _lab = kept.lab;
    _type = kept.type;
    _field.text = kept.field;
    _title.text = kept.title;
    _targets = kept.targets;
    _startsOn = kept.startsOn;
    _endsOn = kept.endsOn;
    _applyMethod.text = kept.applyMethod;
    _content.text = kept.content;
    _files = kept.files;
    _display = kept.display;
  }

  @override
  void initState() {
    super.initState();
    if (_lab == null && widget.labId != null) _pickAsked();
  }

  @override
  void dispose() {
    for (final controller in [_field, _title, _applyMethod, _content]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickAsked() async {
    try {
      final asked = await ref.read(professorProvider(widget.labId!).future);
      if (mounted && _lab == null) _pick(asked);
    } catch (_) {
      // 고르지 못하면 연구실 칸에서 직접 찾는다
    }
  }

  void _pick(Professor lab) {
    final field = lab.researchField.characters.take(_maxField).toString();
    _field.text = field;
    setState(() => _lab = (id: lab.id, name: lab.name, departments: lab.departments));
  }

  bool get _isRecruit => _type == LabPostType.recruit;

  bool get _isDisordered => _isRecruit && _startsOn != null && _endsOn != null && _endsOn!.isBefore(_startsOn!);

  List<String> get _missing => [
    if (_lab == null) '연구실',
    if (_title.text.trim().isEmpty) '제목',
    if (_isRecruit && _targets.isEmpty) '모집 대상',
    if (_isRecruit && _applyMethod.text.trim().isEmpty) '지원 방법',
    if (_content.text.trim().isEmpty) '내용',
  ];

  Future<void> _send() async {
    setState(() => _sending = true);
    final repository = ref.read(labPostRepositoryProvider);
    final LabPostDraft written = (
      type: _type,
      title: _title.text,
      content: _content.text,
      professorId: _lab!.id,
      researchField: _field.text,
      targets: _targets,
      startsOn: _startsOn,
      endsOn: _endsOn,
      applyMethod: _applyMethod.text,
      fileIds: [for (final file in _files) file.id],
    );
    var id = _old?.id;
    final sent = await attempt(context, () async {
      if (id case final post?) {
        await repository.update(post, written);
      } else {
        id = await repository.create(written, _display);
      }
    });
    if (!mounted) return;
    if (!sent) return setState(() => _sending = false);
    AppHaptics.success();
    showNotice(context, _old == null ? '글을 올렸어요' : '글을 고쳤어요');
    // 고친 뒤에는 아래에 깔린 글로 돌아가고, 새 글은 이 화면 자리에 연다
    if (_old != null) {
      ref
        ..invalidate(postThreadProvider(id!))
        ..invalidate(labPostProvider(id!));
      if (context.canPop()) return context.pop();
    }
    context.pushReplacement('/graduate/recruits/$id', extra: _old == null);
  }

  // 연구분야는 연구실을 고르면 저절로 채워져, 고르는 칸과 함께 고칠 때만 견준다
  bool _isChanged() {
    final old = _old, detail = widget.detail;
    return _title.text != (old?.title ?? '') ||
        _applyMethod.text != (detail?.applyMethod ?? '') ||
        _content.text != (detail?.content ?? '') ||
        _startsOn != old?.startsOn ||
        _endsOn != old?.endsOn ||
        !listEquals([for (final file in _files) file.id], [for (final file in detail?.files ?? const []) file.id]) ||
        (old != null &&
            (_type != old.type ||
                _lab?.id != old.professorId ||
                _field.text != old.researchField ||
                !setEquals(_targets, {...old.targets})));
  }

  void _redraw([String? _]) => setState(() {});

  // 연구실을 사칭하기 어렵게 익명은 고를 수 없다. 서버도 막는다
  Future<void> _pickDisplay() async {
    final picked = await pickDisplay(
      context,
      me: widget.me,
      selected: _display,
      choices: const [AuthorDisplay.partial, AuthorDisplay.full],
    );
    if (picked != null && mounted) setState(() => _display = picked);
  }

  @override
  Widget build(BuildContext context) {
    final missing = _missing;
    final isReady = missing.isEmpty && !_isDisordered && !_uploading && !_sending;
    void setFiles(List<Attachment> files) => setState(() => _files = files);
    return BackScaffold(
      title: _titleOf(edits: _old != null),
      actions: [
        SubmitButton(busy: _sending, onPressed: isReady ? _send : null),
        const SizedBox(width: AppSpace.s16),
      ],
      body: LeaveGuard(
        isChanged: _isChanged,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s20,
                  children: [
                    ChipField(
                      label: '어떤 글이에요?',
                      options: [for (final type in LabPostType.values) (type, type.label)],
                      selected: _type,
                      onSelect: (type) => setState(() => _type = type),
                    ),
                    LabPicker(picked: _lab, onPick: _pick, onClear: () => setState(() => _lab = null)),
                    AppTextField(
                      label: '연구분야 (안 적어도 돼요)',
                      controller: _field,
                      maxLength: _maxField,
                      minLines: 1,
                      maxLines: 3,
                    ),
                    AppTextField(label: '제목', controller: _title, maxLength: _maxTitle, onChanged: _redraw),
                    if (_isRecruit) ..._recruitFields(),
                    AppTextField(
                      label: '내용',
                      hint: _isRecruit ? '하는 일과 바라는 점을 적어 주세요' : '연구실에서 알리고 싶은 소식을 적어 주세요',
                      controller: _content,
                      maxLength: _maxContent,
                      minLines: 6,
                      maxLines: null,
                      onChanged: _redraw,
                    ),
                    if (_files.isNotEmpty) AttachmentList(files: _files, onChanged: setFiles, busy: _uploading),
                    if (missing.isNotEmpty) MutedText('아직 비어 있어요: ${missing.join(', ')}'),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s8),
              child: Row(
                children: [
                  Expanded(
                    child: AttachButtons(
                      files: _files,
                      onChanged: setFiles,
                      busy: _uploading,
                      onBusy: (busy) => setState(() => _uploading = busy),
                    ),
                  ),
                  if (_old == null)
                    PickButton(
                      label: _display.label,
                      semanticsLabel: '이름 표시 ${_display.label}',
                      color: context.colors.fgNeutral,
                      filled: true,
                      onPressed: _pickDisplay,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _recruitFields() => [
    LabeledField(
      label: '모집 대상 (복수 선택)',
      child: Wrap(
        spacing: AppSpace.s8,
        runSpacing: AppSpace.s8,
        children: [
          for (final target in LabTarget.values)
            AppChip(
              label: target.label,
              selected: _targets.contains(target),
              onTap: () => setState(
                () => _targets = _targets.contains(target) ? _targets.difference({target}) : {..._targets, target},
              ),
            ),
        ],
      ),
    ),
    DayField(
      label: '모집 시작일 (안 골라도 돼요)',
      day: _startsOn,
      clearable: true,
      onChanged: (day) => setState(() => _startsOn = day),
    ),
    DayField(
      label: '모집 마감일 (비우면 상시 모집)',
      day: _endsOn,
      clearable: true,
      onChanged: (day) => setState(() => _endsOn = day),
    ),
    if (_isDisordered)
      Text(
        '마감일은 시작일과 같거나 그 뒤로 골라 주세요.',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.fgCritical),
      ),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        AppTextField(
          label: '지원 방법',
          hint: '예: 이메일로 자기소개를 보내 주세요',
          controller: _applyMethod,
          maxLength: _maxApplyMethod,
          minLines: 2,
          maxLines: 6,
          onChanged: _redraw,
        ),
        const MutedText('지원 방법에 적은 이메일과 전화번호는 로그인한 학생에게 보여요.'),
      ],
    ),
  ];
}
