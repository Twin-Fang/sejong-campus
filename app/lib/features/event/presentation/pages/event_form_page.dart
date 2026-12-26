import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/domain/entities/departments.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/presentation/widgets/department_picker.dart';
import '../../../club/presentation/widgets/club_fields.dart';
import '../../../club/presentation/widgets/club_form.dart';
import '../../../club/presentation/widgets/club_parts.dart';
import '../../../market/presentation/widgets/form_fields.dart' show ChipField, LabeledField, WhenField;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/event.dart';
import '../../event_providers.dart';
import '../event_labels.dart';
import '../widgets/event_gone.dart';

const _lateChoices = [10, 20, 30, 60];
const _defaultLate = 20;
const _maxCapacity = 10000;

/// 행사 올리기. [id]를 주면 고친다. 동아리 운영진이나 단체를 맡은 학생만 쓴다.
class EventFormPage extends ConsumerWidget {
  const EventFormPage({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id, isNew = id == null;
    final optionsAsync = ref.watch(eventOptionsProvider);
    final AsyncValue<CampusEvent?> oldAsync = isNew ? const AsyncData(null) : ref.watch(eventToEditProvider(id));
    final title = isNew ? '행사 올리기' : '행사 고치기';
    for (final async in <AsyncValue<Object?>>[oldAsync, optionsAsync]) {
      if (async.hasError && !async.isLoading) {
        return BackScaffold(
          title: title,
          body: isEventGone(async.error)
              ? const EventGone()
              : MessageView.error(
                  async.error!,
                  title: isNew ? '행사를 올릴 준비를 하지 못했어요' : '행사를 불러오지 못했어요',
                  onRetry: () {
                    ref.invalidate(eventOptionsProvider);
                    if (!isNew) ref.invalidate(eventToEditProvider(id));
                  },
                ),
        );
      }
    }
    final options = currentOf(optionsAsync), old = currentOf(oldAsync);
    if (options == null || (!isNew && old == null)) return BackScaffold(title: title, body: const SkeletonForm());
    final isHost = isNew ? options.hosts.isNotEmpty : options.hosts.any((host) => host.id == old!.host.id);
    if (!isHost) {
      return BackScaffold(
        title: title,
        body: isNew
            ? const EventGone(title: '맡은 동아리나 단체가 있으면 행사를 올릴 수 있어요', message: '신청할 수 있는 행사를 찾아보세요.')
            : const EventGone(title: '이 행사를 맡은 운영진만 고칠 수 있어요', message: '신청할 수 있는 행사를 찾아보세요.'),
      );
    }
    return _EventForm(options: options, old: old);
  }
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm({required this.options, required this.old});

  final EventOptions options;
  final CampusEvent? old;

  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<_EventForm>
    with KeepsDraft<_EventForm, Map<String, Object?>>, ClubDraft<_EventForm> {
  late final EventTimes? _oldTimes = widget.old?.summary.times;
  late final _name = TextEditingController(text: widget.old?.summary.name);
  late final _place = TextEditingController(text: widget.old?.summary.place);
  late final _capacity = TextEditingController(text: widget.old?.summary.capacity.toString());
  late final _description = TextEditingController(text: widget.old?.description);
  final _department = TextEditingController();
  late String _hostId = widget.old?.host.id ?? widget.options.hosts.first.id;
  late String _method = widget.old?.summary.method ?? widget.options.methods.first.code;
  // 고치지 않은 시각은 받은 값을 그대로 보내야 서버가 바꾼 것으로 보지 않는다
  late DateTime? _opensAt = _oldTimes?.opensAt;
  late DateTime? _closesAt = _oldTimes?.closesAt;
  late DateTime? _receiveStartsAt = _oldTimes?.receiveStartsAt;
  late DateTime? _receiveEndsAt = _oldTimes?.receiveEndsAt;
  late int? _lateMinutes = widget.old == null ? _defaultLate : widget.old!.lateMinutes;
  late bool _leaveAllowed = widget.old?.leaveAllowed ?? false;
  late List<String> _departments = widget.old?.departments ?? const [];
  late bool _isNarrow = _departments.isNotEmpty;

  bool _isPast(DateTime? at) => at != null && !at.isAfter(widget.old!.serverTime);

  /// 신청이 열렸으면 방식과 여는 때를 바꾸지 못하고 수량은 늘리기만 한다. 마감했으면 마감하는 때도 바꾸지 못한다.
  late final bool _isOpened = _isPast(_oldTimes?.opensAt);
  late final bool _isClosed = _isPast(_oldTimes?.closesAt);

  int get _least => _isOpened ? widget.old!.summary.capacity : 1;
  int get _count => int.tryParse(_capacity.text) ?? 0;

  Map<String, TextEditingController> get _fields => {
    'name': _name,
    'place': _place,
    'capacity': _capacity,
    'description': _description,
  };

  @override
  String get draftName => 'event ${widget.old?.summary.id}';

  @override
  Map<String, Object?> get draft => {
    for (final MapEntry(:key, :value) in _fields.entries) key: value.text,
    'hostId': _hostId,
    'method': _method,
    'opensAt': _opensAt?.toIso8601String(),
    'closesAt': _closesAt?.toIso8601String(),
    'receiveStartsAt': _receiveStartsAt?.toIso8601String(),
    'receiveEndsAt': _receiveEndsAt?.toIso8601String(),
    'lateMinutes': _lateMinutes,
    'leaveAllowed': _leaveAllowed,
    'departments': _departments,
    'isNarrow': _isNarrow,
  };

  @override
  set draft(Map<String, Object?> kept) {
    DateTime? at(String key) => DateTime.tryParse(kept[key] as String? ?? '');
    for (final MapEntry(:key, :value) in _fields.entries) {
      value.text = kept[key]! as String;
    }
    _hostId = kept['hostId']! as String;
    _method = kept['method']! as String;
    _opensAt = at('opensAt');
    _closesAt = at('closesAt');
    _receiveStartsAt = at('receiveStartsAt');
    _receiveEndsAt = at('receiveEndsAt');
    _lateMinutes = kept['lateMinutes'] as int?;
    _leaveAllowed = kept['leaveAllowed']! as bool;
    _departments = kept['departments']! as List<String>;
    _isNarrow = kept['isNarrow']! as bool;
  }

  @override
  void dispose() {
    for (final field in [..._fields.values, _department]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<String?> _send() async {
    final repository = ref.read(eventRepositoryProvider), old = widget.old;
    final description = _description.text.trim();
    final EventInput input = (
      host: old?.host ?? _hostOf(_hostId),
      name: _name.text.trim(),
      description: description.isEmpty ? null : description,
      place: _place.text.trim(),
      capacity: _count,
      method: _method,
      times: (
        opensAt: _opensAt!,
        closesAt: _closesAt!,
        receiveStartsAt: _receiveStartsAt!,
        receiveEndsAt: _receiveEndsAt!,
      ),
      lateMinutes: _lateMinutes,
      leaveAllowed: _leaveAllowed,
      departments: _isNarrow ? _departments : const [],
    );
    if (old != null) {
      await repository.update(old.summary.id, input);
      return null;
    }
    return '/events/${await repository.create(input)}/manage';
  }

  ({String type, String id}) _hostOf(String id) {
    final host = widget.options.hosts.firstWhere((host) => host.id == id);
    return (type: host.type, id: host.id);
  }

  /// 아직 채우지 않았거나 고쳐야 하는 것. 모두 됐으면 null이다.
  String? get _missing {
    if (_name.text.trim().isEmpty) return '행사 이름을 적어 주세요';
    if (_opensAt == null || _closesAt == null) return '신청받는 때를 골라 주세요';
    if (_count < _least) return _isOpened ? '$_least명보다 줄일 수는 없어요' : '몇 명인지 적어 주세요';
    if (_count > _maxCapacity) return '10,000명까지 정할 수 있어요';
    if (_receiveStartsAt == null || _receiveEndsAt == null) return '나눠 주는 때를 골라 주세요';
    if (_place.text.trim().isEmpty) return '받는 곳을 적어 주세요';
    return null;
  }

  /// 목록에 있는 학과를 고르면 더하고 칸을 비운다.
  void _pickDepartment() => setState(() {
    final name = _department.text;
    if (!isDepartment(name)) return;
    if (!_departments.contains(name)) _departments = [..._departments, name];
    _department.clear();
  });

  @override
  Widget build(BuildContext context) {
    final isNew = widget.old == null, missing = _missing;
    final (:hosts, :methods) = widget.options;
    final lateChoices = {..._lateChoices, ?widget.old?.lateMinutes}.toList()..sort();
    return ClubForm(
      title: isNew ? '행사 올리기' : '행사 고치기',
      submitLabel: keepWords(missing ?? (isNew ? '행사 올리기' : '저장하기')),
      doneMessage: isNew ? '행사를 올렸어요' : '행사를 고쳤어요',
      leaveTitle: isNew ? '올리지 않고 나갈까요?' : '저장하지 않고 나갈까요?',
      leaveMessage: isNew ? '적은 내용이 사라져요.' : '고친 내용이 사라져요.',
      fallback: '/events',
      isDirty: isDirty,
      isReady: missing == null,
      onSubmit: _send,
      children: [
        if (isNew)
          ChipField(
            label: '올리는 곳',
            options: [for (final host in hosts) (host.id, host.name)],
            selected: _hostId,
            onSelect: (id) => setState(() => _hostId = id),
          ),
        AppTextField(label: '행사 이름', hint: '기말고사 간식 나눔', controller: _name, maxLength: 60, onChanged: redraw),
        ClubLocked(
          locked: _isOpened,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('어떻게 정할까요?', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
              for (final method in methods)
                ClubChoice(
                  label: method.label,
                  about: methodNote(method),
                  selected: method.code == _method,
                  onTap: () => setState(() => _method = method.code),
                ),
            ],
          ),
        ),
        ClubLocked(
          locked: _isOpened,
          child: WhenField(label: '신청을 여는 때', at: _opensAt, onChanged: (at) => setState(() => _opensAt = at)),
        ),
        ClubLocked(
          locked: _isClosed,
          child: WhenField(label: '신청을 마감하는 때', at: _closesAt, onChanged: (at) => setState(() => _closesAt = at)),
        ),
        if (_isOpened) const ClubNote('이미 신청이 열려서 정하는 방식과 여는 때는 그대로예요. 몇 명인지는 늘릴 수 있어요.'),
        AppTextField(
          label: '몇 명',
          hint: '300',
          controller: _capacity,
          maxLength: 5,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: redraw,
        ),
        ChipField<int?>(
          label: '늦으면 다음 순번에게 넘기기',
          options: [(null, '넘기지 않기'), for (final minutes in lateChoices) (minutes, '$minutes분 뒤')],
          selected: _lateMinutes,
          onSelect: (minutes) => setState(() => _lateMinutes = minutes),
        ),
        WhenField(
          label: '나눠 주기 시작하는 때',
          at: _receiveStartsAt,
          onChanged: (at) => setState(() => _receiveStartsAt = at),
        ),
        WhenField(label: '나눠 주기 끝나는 때', at: _receiveEndsAt, onChanged: (at) => setState(() => _receiveEndsAt = at)),
        AppTextField(label: '받는 곳', hint: '대양홀 앞 운동장', controller: _place, maxLength: 100, onChanged: redraw),
        LabeledField(
          label: '신청할 수 있는 사람',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s12,
            children: [
              Wrap(
                spacing: AppSpace.s8,
                runSpacing: AppSpace.s8,
                children: [
                  AppChip(label: '재학생', selected: !_leaveAllowed, onTap: () => setState(() => _leaveAllowed = false)),
                  AppChip(label: '휴학생도', selected: _leaveAllowed, onTap: () => setState(() => _leaveAllowed = true)),
                  AppChip(label: '학과 고르기', selected: _isNarrow, onTap: () => setState(() => _isNarrow = !_isNarrow)),
                ],
              ),
              if (_isNarrow) ...[
                DepartmentPicker(controller: _department, hint: '학과 이름을 적어 주세요', onChanged: _pickDepartment),
                if (_departments.isEmpty)
                  Text(keepWords('학과를 고르지 않으면 모든 학과가 신청할 수 있어요.'), style: Theme.of(context).textTheme.bodyMedium)
                else
                  Wrap(
                    spacing: AppSpace.s8,
                    runSpacing: AppSpace.s8,
                    children: [
                      for (final name in _departments)
                        AppChip(
                          label: name,
                          selected: true,
                          isRemovable: true,
                          onTap: () => setState(
                            () => _departments = [
                              for (final one in _departments)
                                if (one != name) one,
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ],
          ),
        ),
        ClubTextArea(
          label: '안내 (없어도 돼요)',
          hint: '줄 서는 곳, 가져올 것을 적어 주세요',
          controller: _description,
          maxLength: 1000,
          onChanged: redraw,
        ),
      ],
    );
  }
}
