import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../market/presentation/widgets/form_fields.dart' show WhenField;
import '../../club_providers.dart';
import '../../domain/entities/club_office.dart';
import '../interview_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_form.dart';
import '../widgets/club_parts.dart';
import '../widgets/day_field.dart';

const _maxDays = 14;

/// 면접 시간을 열거나 고친다.
class InterviewFormPage extends ConsumerWidget {
  const InterviewFormPage({super.key, required this.id, required this.postId});

  final String id;
  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ClubItemKey key = (clubId: id, id: postId);
    final async = ref.watch(recruitApplicationsProvider(key));
    if (async.value case final found?) return _InterviewForm(itemKey: key, found: found);
    return BackScaffold(
      title: '면접 시간',
      body: async.hasError && !async.isLoading
          ? MessageView.error(
              async.error!,
              title: '면접 시간을 불러오지 못했어요',
              onRetry: () => ref.invalidate(recruitApplicationsProvider(key)),
            )
          : const SkeletonForm(),
    );
  }
}

typedef _Window = ({DateTime? day, String startsTime, String endsTime});

class _InterviewForm extends ConsumerStatefulWidget {
  const _InterviewForm({required this.itemKey, required this.found});

  final ClubItemKey itemKey;
  final RecruitApplications found;

  @override
  ConsumerState<_InterviewForm> createState() => _InterviewFormState();
}

class _InterviewFormState extends ConsumerState<_InterviewForm>
    with KeepsDraft<_InterviewForm, Map<String, Object?>>, ClubDraft<_InterviewForm> {
  late final InterviewDraft? _old = widget.found.interview?.draft;
  late List<_Window> _windows = _old == null
      ? [(day: null, startsTime: '18:00', endsTime: '20:00')]
      : [for (final it in _old.windows) (day: it.day, startsTime: it.startsTime, endsTime: it.endsTime)];
  late final _minutes = TextEditingController(text: '${_old?.minutes ?? 20}');
  late final _capacity = TextEditingController(text: '${_old?.capacity ?? 1}');
  late final _place = TextEditingController(text: _old?.place);
  late DateTime? _until = _old?.answerUntil;

  @override
  String get draftName => 'club-interview ${widget.itemKey.id}';

  @override
  Map<String, Object?> get draft => {
    'windows': [
      for (final it in _windows) [it.day?.toIso8601String(), it.startsTime, it.endsTime],
    ],
    'minutes': _minutes.text,
    'capacity': _capacity.text,
    'place': _place.text,
    'until': _until?.toIso8601String(),
  };

  @override
  set draft(Map<String, Object?> kept) {
    _windows = [
      for (final it in (kept['windows']! as List).cast<List<Object?>>())
        (day: DateTime.tryParse(it[0] as String? ?? ''), startsTime: it[1]! as String, endsTime: it[2]! as String),
    ];
    _minutes.text = kept['minutes']! as String;
    _capacity.text = kept['capacity']! as String;
    _place.text = kept['place']! as String;
    _until = DateTime.tryParse(kept['until'] as String? ?? '');
  }

  @override
  void dispose() {
    for (final it in [_minutes, _capacity, _place]) {
      it.dispose();
    }
    super.dispose();
  }

  List<RecruitApplication> get _people => [
    for (final it in widget.found.applications)
      if (isInterviewee(widget.found.process, it)) it,
  ];

  /// 이미 시간을 알린 학생이 있어 장소와 답변 마감만 바꿀 수 있는지.
  bool get _isFixed => _people.any((it) => it.interview.sent);

  List<InterviewWindow>? get _filled => _windows.any((it) => it.day == null)
      ? null
      : [for (final it in _windows) (day: it.day!, startsTime: it.startsTime, endsTime: it.endsTime)];

  int get _length => int.tryParse(_minutes.text) ?? 0;

  int get _seats => int.tryParse(_capacity.text) ?? 0;

  String? get _problem {
    final windows = _filled, until = _until;
    if (_length < 5 || _length > 180) return '한 번에 걸리는 시간은 5분부터 180분까지 적어 주세요.';
    if (_seats < 1 || _seats > 20) return '같은 시간에 보는 인원은 1명부터 20명까지 적어 주세요.';
    if (windows == null) return null;
    if (windows.any((it) => slotCount(it, _length) < 1)) return '끝나는 시간은 시작하는 시간보다 면접 한 번만큼은 뒤여야 해요.';
    if (until != null && windows.any((it) => !until.isBefore(startOf(it)))) return '답을 받는 마감은 첫 면접보다 먼저여야 해요.';
    return null;
  }

  Future<String?> _send() async {
    final (:clubId, :id) = widget.itemKey;
    await ref.read(clubOfficeRepositoryProvider).saveInterview(clubId, id, (
      windows: _filled!,
      minutes: _length,
      capacity: _seats,
      place: _place.text.trim(),
      answerUntil: _until!,
    ));
    ref.invalidate(clubManageTasksProvider(clubId));
    await ref.refresh(recruitApplicationsProvider(widget.itemKey).future).then((_) {}, onError: (_) {});
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final windows = _filled, problem = _problem, waiting = _people.where((it) => !it.interview.sent).length;
    final count = windows == null || problem != null ? 0 : windows.fold(0, (sum, it) => sum + slotCount(it, _length));
    final isNew = _old == null;
    return ClubForm(
      title: isNew ? '면접 시간 열기' : '면접 시간 고치기',
      submitLabel: isNew ? (waiting > 0 ? '$waiting명에게 되는 시간 물어보기' : '면접 시간 열기') : '고친 시간 저장하기',
      doneMessage: isNew ? '면접 시간을 열었어요' : '면접 시간을 고쳤어요',
      isDirty: isDirty,
      isReady: count > 0 && _place.text.trim().isNotEmpty && _until != null,
      fallback: '/clubs/${widget.itemKey.clubId}/manage/recruits/${widget.itemKey.id}',
      onSubmit: _send,
      children: [
        if (_isFixed)
          const ClubNote('이미 시간을 알린 학생이 있어서 장소와 답변 마감만 바꿀 수 있어요.')
        else ...[
          for (final (index, it) in _windows.indexed) _windowFields(index, it),
          if (_windows.length < _maxDays)
            ClubButtons([
              (
                '날짜 더하기',
                () => setState(
                  () => _windows = [
                    ..._windows,
                    (day: null, startsTime: _windows.last.startsTime, endsTime: _windows.last.endsTime),
                  ],
                ),
              ),
            ]),
          AppTextField(
            label: '한 번에 걸리는 시간(분)',
            controller: _minutes,
            maxLength: 3,
            keyboardType: TextInputType.number,
            onChanged: redraw,
          ),
          AppTextField(
            label: '같은 시간에 보는 인원',
            controller: _capacity,
            maxLength: 2,
            keyboardType: TextInputType.number,
            onChanged: redraw,
          ),
        ],
        AppTextField(label: '장소나 온라인 회의 링크', hint: '학생회관 동아리방', controller: _place, maxLength: 300, onChanged: redraw),
        WhenField(label: '언제까지 답을 받을까요?', at: _until, onChanged: (at) => setState(() => _until = at)),
        if (problem != null)
          ClubFieldError(problem)
        else if (count > 0 && !_isFixed)
          ClubNote(
            '$count번 열고 ${count * _seats}명까지 볼 수 있어요.'
            '${count * _seats < waiting ? ' 면접할 학생은 $waiting명이에요. 시간을 더 열어 주세요.' : ''}',
          ),
      ],
    );
  }

  Widget _windowFields(int index, _Window it) {
    void change(_Window next) => setState(() => _windows = [..._windows]..[index] = next);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        DayField(
          label: _windows.length > 1 ? '면접하는 날 ${index + 1}' : '면접하는 날',
          day: it.day,
          clearable: false,
          onChanged: (day) => change((day: day, startsTime: it.startsTime, endsTime: it.endsTime)),
        ),
        Row(
          spacing: AppSpace.s8,
          children: [
            Expanded(
              child: ClockField(
                label: '시작',
                time: it.startsTime,
                onChanged: (time) => change((day: it.day, startsTime: time, endsTime: it.endsTime)),
              ),
            ),
            Expanded(
              child: ClockField(
                label: '끝',
                time: it.endsTime,
                onChanged: (time) => change((day: it.day, startsTime: it.startsTime, endsTime: time)),
              ),
            ),
          ],
        ),
        if (_windows.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(
              label: '이 날 빼기',
              onPressed: () => setState(() => _windows = [..._windows]..removeAt(index)),
            ),
          ),
      ],
    );
  }
}
