import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../market/presentation/widgets/form_fields.dart' show WhenField;
import '../../club_providers.dart';
import '../../domain/entities/club_activity.dart';
import '../../domain/entities/club_event_form.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_form.dart';
import '../widgets/club_item_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/past_forms_sheet.dart';
import '../widgets/questions_field.dart';

/// 행사 만들기. [eventId]를 주면 고친다.
class ClubEventFormPage extends StatelessWidget {
  const ClubEventFormPage({super.key, required this.id, this.eventId});

  final String id;
  final String? eventId;

  @override
  Widget build(BuildContext context) => ClubItemView(
    clubId: id,
    title: eventId == null ? '행사 만들기' : '행사 고치기',
    what: '행사를',
    provider: eventId == null ? null : clubEventProvider((clubId: id, id: eventId!)),
    builder: (old) => _EventForm(clubId: id, old: old),
  );
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm({required this.clubId, required this.old});

  final String clubId;
  final ClubEvent? old;

  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

/// 참석을 받는 방법.
enum _Mode {
  ask('참석하는지만 묻기', '참석할게요, 참석하지 않아요로 답해요'),
  form('신청서로 받기', '질문을 만들고 참가비도 받을 수 있어요'),
  none('묻지 않기', '행사만 알려요');

  const _Mode(this.label, this.about);

  final String label;
  final String about;
}

/// 신청서로 받으면 질문과 참가비를 다음 화면에서 차례로 정한다.
enum _Step { event, questions, fee }

const _maxFee = 1000000;

class _EventFormState extends ConsumerState<_EventForm>
    with KeepsDraft<_EventForm, Map<String, Object?>>, ClubDraft<_EventForm> {
  late final _name = TextEditingController(text: widget.old?.name);
  late final _place = TextEditingController(text: widget.old?.place);
  late final _description = TextEditingController(text: widget.old?.description);
  late DateTime? _startsAt = widget.old?.startsAt;
  late DateTime? _endsAt = widget.old?.endsAt;
  late DateTime? _answerUntil = widget.old?.answerUntil;
  late _Mode _mode = switch (widget.old) {
    null => _Mode.ask,
    ClubEvent(form: _?) => _Mode.form,
    ClubEvent(:final answerable) => answerable ? _Mode.ask : _Mode.none,
  };
  late List<QuestionDraft> _questions = [...?widget.old?.form?.questions.map(QuestionDraft.of)];
  late final ClubEventFee? _oldFee = widget.old?.form?.fee;
  late bool _paid = _oldFee != null;
  late final _amount = TextEditingController(text: _oldFee?.amount.toString());
  late final _bank = TextEditingController(text: _oldFee?.bank);
  late final _accountNumber = TextEditingController(text: _oldFee?.accountNumber);
  late final _accountHolder = TextEditingController(text: _oldFee?.accountHolder);
  late DateTime? _feeUntil = _oldFee?.until;
  late bool _receipt = _oldFee?.receipt ?? true;
  _Step _step = _Step.event;

  /// 이미 신청한 사람이 있어 질문과 금액을 바꿀 수 없다.
  bool get _isLocked => widget.old?.review?.locked ?? false;

  Map<String, TextEditingController> get _fields => {
    'name': _name,
    'place': _place,
    'description': _description,
    'amount': _amount,
    'bank': _bank,
    'accountNumber': _accountNumber,
    'accountHolder': _accountHolder,
  };

  @override
  String get draftName => 'club-event ${widget.clubId} ${widget.old?.id}';

  @override
  Map<String, Object?> get draft => {
    for (final MapEntry(:key, :value) in _fields.entries) key: value.text,
    'startsAt': _startsAt?.toIso8601String(),
    'endsAt': _endsAt?.toIso8601String(),
    'answerUntil': _answerUntil?.toIso8601String(),
    'mode': _mode.name,
    'questions': [for (final question in _questions) question.toJson()],
    'paid': _paid,
    'feeUntil': _feeUntil?.toIso8601String(),
    'receipt': _receipt,
  };

  @override
  set draft(Map<String, Object?> kept) {
    DateTime? at(String key) => DateTime.tryParse(kept[key] as String? ?? '');
    for (final MapEntry(:key, :value) in _fields.entries) {
      value.text = kept[key]! as String;
    }
    _startsAt = at('startsAt');
    _endsAt = at('endsAt');
    _answerUntil = at('answerUntil');
    _mode = _Mode.values.byName(kept['mode']! as String);
    _questions = [for (final json in kept['questions']! as List) QuestionDraft.fromJson(json as Map<String, Object?>)];
    _paid = kept['paid']! as bool;
    _feeUntil = at('feeUntil');
    _receipt = kept['receipt']! as bool;
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  Future<String?> _send() async {
    final old = widget.old;
    final id = await ref.read(clubActivityRepositoryProvider).saveEvent(widget.clubId, old?.id, (
      name: _name.text.trim(),
      place: _place.text.trim(),
      startsAt: _startsAt!,
      endsAt: _endsAt,
      description: _description.text.trim(),
      answerable: _mode != _Mode.none,
      answerUntil: _mode == _Mode.none ? null : _answerUntil,
      form: _mode == _Mode.form
          ? (questions: [for (final question in _questions) question.toQuestion()], fee: _paid ? _fee : null)
          : null,
    ));
    refreshActivity(ref);
    if (old == null) return '/clubs/${widget.clubId}/events/$id';
    ref.invalidate(clubEventProvider((clubId: widget.clubId, id: id)));
    return null;
  }

  int get _amountValue => int.tryParse(_amount.text) ?? 0;

  bool get _isAccountWrong => !RegExp(r'^[\d -]*$').hasMatch(_accountNumber.text);

  ClubEventFee get _fee => (
    amount: _amountValue,
    bank: _bank.text.trim(),
    accountNumber: _accountNumber.text.trim(),
    accountHolder: _accountHolder.text.trim(),
    until: _feeUntil!,
    receipt: _receipt,
  );

  bool get _isFeeReady => _paid
      ? _amountValue > 0 &&
            _amountValue <= _maxFee &&
            !_isAccountWrong &&
            _feeUntil != null &&
            [_bank, _accountNumber, _accountHolder].every((it) => it.text.trim().isNotEmpty)
      : _questions.isNotEmpty;

  void _go(_Step step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = step);
  }

  Future<void> _loadPast() async {
    final picked = await showAppBottomSheet<PastEventForm>(
      context,
      builder: (_) => PastFormsSheet(clubId: widget.clubId),
    );
    if (picked == null || !mounted) return;
    final before = _questions;
    setState(() => _questions = [...picked.questions.map(QuestionDraft.of)]);
    // 칸이 화면에서 빠진 뒤에 버린다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final question in before) {
        question.dispose();
      }
    });
    showNotice(context, '지난 신청서를 불러왔어요');
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.old == null, isForm = _mode == _Mode.form;
    final startsAt = _startsAt, endsAt = _endsAt, answerUntil = _answerUntil;
    final isEndWrong = startsAt != null && endsAt != null && !endsAt.isAfter(startsAt);
    final isUntilWrong =
        _mode != _Mode.none && startsAt != null && answerUntil != null && answerUntil.isAfter(startsAt);
    final isEventReady = _name.text.trim().isNotEmpty && startsAt != null && !isEndWrong && !isUntilWrong;
    final areQuestionsReady = _questions.every((it) => it.isReady);
    final save = isNew ? '행사 만들기' : '고친 행사 저장하기';
    return ClubForm(
      key: ValueKey(_step),
      title: switch (_step) {
        _Step.event => isNew ? '행사 만들기' : '행사 고치기',
        _Step.questions => '참석 신청서',
        _Step.fee => '참가비',
      },
      submitLabel: switch (_step) {
        _Step.event when isForm => isNew ? '신청서 만들기' : '신청서 고치기',
        _Step.questions => '참가비 정하기',
        _ => save,
      },
      doneMessage: isNew ? '행사를 만들었어요' : '행사를 고쳤어요',
      isDirty: isDirty,
      isReady: switch (_step) {
        _Step.event => isEventReady,
        _Step.questions => areQuestionsReady,
        _Step.fee => isEventReady && areQuestionsReady && _isFeeReady,
      },
      onBack: switch (_step) {
        _Step.event => null,
        _Step.questions => () => _go(_Step.event),
        _Step.fee => () => _go(_Step.questions),
      },
      onNext: switch (_step) {
        _Step.event when isForm => () => _go(_Step.questions),
        _Step.questions => () => _go(_Step.fee),
        _ => null,
      },
      onSubmit: _send,
      children: switch (_step) {
        _Step.event => _eventFields(isEndWrong: isEndWrong, isUntilWrong: isUntilWrong),
        _Step.questions => _questionFields(),
        _Step.fee => _feeFields(),
      },
    );
  }

  List<Widget> _eventFields({required bool isEndWrong, required bool isUntilWrong}) => [
    ClubNote(widget.old == null ? '부원과 운영진에게 보이고 알림이 가요. 만든 뒤에 다른 동아리를 초대할 수 있어요.' : '시간이나 장소를 바꾸면 부원에게 알려요.'),
    AppTextField(label: '행사 이름', hint: '겨울 정기 공연', controller: _name, maxLength: 60, onChanged: redraw),
    WhenField(label: '시작하는 때', at: _startsAt, onChanged: (at) => setState(() => _startsAt = at)),
    OptionalWhenField(label: '끝나는 때 (없어도 돼요)', at: _endsAt, onChanged: (at) => setState(() => _endsAt = at)),
    if (isEndWrong) const ClubFieldError('끝나는 때를 시작하는 때보다 늦게 골라 주세요.'),
    AppTextField(label: '장소 (없어도 돼요)', hint: '학생회관 소극장', controller: _place, maxLength: 100, onChanged: redraw),
    ClubTextArea(label: '설명 (없어도 돼요)', controller: _description, maxLength: 1000, onChanged: redraw),
    ClubLocked(
      locked: _isLocked,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('참석을 어떻게 받을까요?', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
          for (final mode in _Mode.values)
            ClubChoice(
              label: mode.label,
              about: mode.about,
              selected: mode == _mode,
              onTap: () => setState(() => _mode = mode),
            ),
        ],
      ),
    ),
    if (_isLocked) const ClubNote('이미 신청한 사람이 있어서 참석을 받는 방법은 바꿀 수 없어요.'),
    if (_mode != _Mode.none)
      OptionalWhenField(
        label: '언제까지 답을 받을까요? (없으면 시작할 때까지)',
        at: _answerUntil,
        onChanged: (at) => setState(() => _answerUntil = at),
      ),
    if (isUntilWrong) const ClubFieldError('답을 받는 마감은 시작하기 전으로 골라 주세요.'),
  ];

  List<Widget> _questionFields() => [
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ClubHeading('무엇을 물어볼까요?'),
        ClubNote(
          _isLocked ? '이미 신청한 사람이 있어서 질문은 바꿀 수 없어요.' : '이름, 학번, 학과, 학년은 따로 묻지 않아도 함께 받아요. 질문 없이 참가비만 받을 수도 있어요.',
        ),
        if (!_isLocked) ClubButtons([('지난 신청서 불러오기', _loadPast)]),
      ],
    ),
    ClubLocked(
      locked: _isLocked,
      child: QuestionsField(questions: _questions, isLocked: _isLocked, isEvent: true, onChanged: redraw),
    ),
  ];

  List<Widget> _feeFields() => [
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ClubHeading('참가비를 받을까요?'),
        ClubNote(
          _isLocked
              ? '이미 신청한 사람이 있어서 금액은 바꿀 수 없어요. 계좌와 기한은 바꿀 수 있어요.'
              : '부원이 동아리 계좌로 직접 보내요. 여기에서는 계좌를 알려 주고 냈는지 확인해요.',
        ),
      ],
    ),
    AppSwitchRow(
      label: '참가비 받기',
      padding: EdgeInsets.zero,
      value: _paid,
      onChanged: _isLocked ? null : (paid) => setState(() => _paid = paid),
    ),
    if (_paid) ...[
      ClubLocked(
        locked: _isLocked,
        child: AppTextField(
          label: '금액 (원)',
          hint: '35000',
          controller: _amount,
          maxLength: 9,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: redraw,
        ),
      ),
      if (_amountValue > _maxFee) const ClubFieldError('참가비는 100만 원까지 적을 수 있어요.'),
      AppTextField(label: '은행', controller: _bank, maxLength: 20, onChanged: redraw),
      AppTextField(
        label: '계좌번호',
        controller: _accountNumber,
        maxLength: 30,
        // 숫자와 붙임표를 함께 적는 자판이다
        keyboardType: TextInputType.datetime,
        onChanged: redraw,
      ),
      if (_isAccountWrong) const ClubFieldError('계좌번호는 숫자와 -로 적어 주세요.'),
      AppTextField(label: '예금주', controller: _accountHolder, maxLength: 20, onChanged: redraw),
      WhenField(label: '언제까지 보낼까요?', at: _feeUntil, onChanged: (at) => setState(() => _feeUntil = at)),
      AppSwitchRow(
        label: '송금 캡처 받기',
        description: '신청서에 캡처를 올리는 칸이 생겨요',
        padding: EdgeInsets.zero,
        value: _receipt,
        onChanged: (receipt) => setState(() => _receipt = receipt),
      ),
    ] else if (_questions.isEmpty)
      const ClubNote('질문을 넣거나 참가비를 받으면 행사를 만들 수 있어요.'),
  ];
}
