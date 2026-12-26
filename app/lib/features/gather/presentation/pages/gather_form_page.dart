import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/presentation/widgets/step_bar.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../group_chat/group_chat_providers.dart';
import '../../../market/presentation/widgets/bottom_dock.dart';
import '../../../market/presentation/widgets/detail_body.dart' show DetailTip;
import '../../../market/presentation/widgets/form_fields.dart' show LabeledField;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../meet/presentation/meet_labels.dart' show askLeave;
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/gathering.dart';
import '../../gather_providers.dart';
import '../gather_labels.dart';
import '../providers/gather_data_providers.dart';
import '../widgets/fare_shares.dart';
import '../widgets/gather_fields.dart';
import '../widgets/gather_loader.dart';
import '../widgets/gather_rows.dart';

const _maxPeople = 100;
const _maxTaxi = 4;
const _taxiDays = 7;
const _maxDays = 364;
const _maxFare = 1000000;
const _maxRoles = 10;
const _roleNames = ['기획', '디자인', '개발', '영상', '발표'];
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 글 올리기. 종류를 먼저 고르고 하나씩 묻는다. [type]부터 [until]까지는 공모전처럼 다른 화면에서 채워 온 값이다.
class GatherFormPage extends StatelessWidget {
  const GatherFormPage({super.key, this.type, this.title, this.until});

  final GatherType? type;
  final String? title;
  final DateTime? until;

  @override
  Widget build(BuildContext context) => CommunityGate(
    failed: '같이 하기를 불러오지 못했어요',
    frame: (body) => BackScaffold(title: '글 올리기', body: body),
    builder: (_) => _Form(type: type, title: title, until: until),
  );
}

/// 글 고치기. 올릴 때 물은 것을 한 화면에 모아 고친다.
class GatherEditPage extends StatelessWidget {
  const GatherEditPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => GatherLoader(
    id: id,
    title: '글 고치기',
    mineOnly: true,
    builder: (_, detail) => _Form(detail: detail),
  );
}

enum _Step { when, route, ride, similar, seats, roles, course, place, words, how }

List<_Step> _stepsOf(GatherType type) => switch (type) {
  GatherType.meal || GatherType.hobby => const [_Step.when, _Step.words, _Step.how],
  GatherType.taxi => const [_Step.route, _Step.ride, _Step.similar, _Step.seats],
  GatherType.project || GatherType.contest => const [_Step.roles, _Step.words, _Step.how],
  GatherType.course => const [_Step.course, _Step.words, _Step.how],
  GatherType.study || GatherType.etc => const [_Step.place, _Step.words, _Step.how],
};

/// 제목과 소개의 보기.
({String title, String content}) _exampleOf(GatherType type) => switch (type) {
  GatherType.meal => (title: '학생회관에서 점심 먹어요', content: '어디에서 만날지, 어떤 자리인지 적어 주세요'),
  GatherType.hobby => (title: '운동장에서 가볍게 달려요', content: '어떻게 할지, 준비할 것이 있는지 적어 주세요'),
  GatherType.project => (title: '캠퍼스 분실물 앱 같이 만들어요', content: '무엇을 언제까지 만들지, 얼마나 자주 만날지 적어 주세요'),
  GatherType.contest => (title: '공공데이터 공모전 나가요', content: '어떤 공모전이고 무엇을 해보고 싶은지 적어 주세요'),
  GatherType.study => (title: '겨울방학 토익 스터디', content: '무엇을 어떻게 공부할지 적어 주세요'),
  GatherType.course => (title: '운영체제 발표 팀플 같이 해요', content: '어떤 과제이고 어떻게 나눌지 적어 주세요'),
  GatherType.taxi || GatherType.etc => (title: '주말 벼룩시장 같이 가요', content: '무엇을 같이 할지 적어 주세요'),
};

class _Form extends ConsumerStatefulWidget {
  const _Form({this.detail, this.type, this.title, this.until});

  final GatherDetail? detail;
  final GatherType? type;
  final String? title;
  final DateTime? until;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

typedef _RoleDraft = ({String name, int capacity});

typedef _Draft = ({
  GatherType? type,
  int at,
  String title,
  String content,
  String place,
  String fare,
  String departure,
  String destination,
  DateTime? day,
  TimeOfDay? time,
  DateTime? until,
  bool isApproval,
  int capacity,
  List<_RoleDraft> roles,
  String? courseNumber,
  String? section,
  bool isSectionOnly,
});

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  late final _item = widget.detail?.item;
  late final _deadline = _item == null ? null : seoulTime(_item.deadline);
  late final _title = TextEditingController(text: _item?.title ?? widget.title);
  late final _content = TextEditingController(text: widget.detail?.content);
  late final _place = TextEditingController(text: _item?.place);
  late final _fare = TextEditingController(text: _item?.fare == null ? null : _digitsText('${_item!.fare}'));
  final _roleName = TextEditingController();
  late GatherType? _type = _item?.type ?? widget.type;
  int _at = 0;
  late String _departure = _item?.departure ?? '';
  late String _destination = _item?.destination ?? '';

  /// 만나는 날과 시각. 서울의 것이다.
  late DateTime? _day = _deadline == null ? null : DateUtils.dateOnly(_deadline);
  late TimeOfDay? _time = _deadline == null ? null : TimeOfDay.fromDateTime(_deadline);

  /// 모집을 마치는 날.
  late DateTime? _until = _deadline == null ? widget.until : DateUtils.dateOnly(_deadline);
  late bool _isApproval = _item?.isApproval ?? widget.type?.hasRoles ?? false;
  late int _capacity = _item?.capacity ?? 4;
  late List<_RoleDraft> _roles = [
    for (final role in _item?.roles ?? const <GatherRole>[]) (name: role.name, capacity: role.capacity),
  ];
  String? _courseNumber;
  late String? _section = _item?.section;
  late bool _isSectionOnly = _item?.isSectionOnly ?? true;

  late final _Draft _initial;
  List<Gathering> _similar = const [];
  bool _isNamingRole = false;
  bool _busy = false;

  @override
  String get draftName => 'gather ${_item?.id ?? widget.title}';

  @override
  _Draft get draft => (
    type: _type,
    at: _at,
    title: _title.text,
    content: _content.text,
    place: _place.text,
    fare: _fare.text,
    departure: _departure,
    destination: _destination,
    day: _day,
    time: _time,
    until: _until,
    isApproval: _isApproval,
    capacity: _capacity,
    roles: _roles,
    courseNumber: _courseNumber,
    section: _section,
    isSectionOnly: _isSectionOnly,
  );

  @override
  set draft(_Draft kept) {
    _type = kept.type;
    _at = kept.at;
    _title.text = kept.title;
    _content.text = kept.content;
    _place.text = kept.place;
    _fare.text = kept.fare;
    _departure = kept.departure;
    _destination = kept.destination;
    _day = kept.day;
    _time = kept.time;
    _until = kept.until;
    _isApproval = kept.isApproval;
    _capacity = kept.capacity;
    _roles = kept.roles;
    _courseNumber = kept.courseNumber;
    _section = kept.section;
    _isSectionOnly = kept.isSectionOnly;
  }

  @override
  void initState() {
    // 돌려받은 것과 견주지 않게 먼저 담는다
    _initial = draft;
    super.initState();
  }

  @override
  void dispose() {
    for (final controller in [_title, _content, _place, _fare, _roleName]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _isEditing => _item != null;

  /// 나가면 사라질 것이 있다. 종류만 골랐으면 아니다.
  bool get _isDirty {
    final now = draft;
    return now.title != _initial.title ||
        now.content != _initial.content ||
        now.place != _initial.place ||
        now.fare != _initial.fare ||
        now.departure != _initial.departure ||
        now.destination != _initial.destination ||
        now.day != _initial.day ||
        now.time != _initial.time ||
        now.until != _initial.until ||
        !identical(now.roles, _initial.roles) ||
        now.section != _initial.section ||
        _isEditing && (now.capacity != _initial.capacity || now.isSectionOnly != _initial.isSectionOnly);
  }

  List<_Step> get _steps => _stepsOf(_type!);
  int get _fareAmount => int.tryParse(_fare.text.replaceAll(',', '')) ?? 0;
  int get _roleTotal => _roles.fold(0, (sum, role) => sum + role.capacity);

  /// 고른 날과 시각. 덜 골랐으면 null이다.
  DateTime? get _meetsAt {
    final day = _day, time = _time;
    return day == null || time == null ? null : _fromSeoul(day, time.hour, time.minute);
  }

  /// 지난 시각은 올릴 수 없다. 고칠 때 시각을 그대로 두면 지났어도 된다.
  bool get _isLate {
    final at = _meetsAt;
    return at != null && !at.isAfter(DateTime.now()) && !(_isEditing && at == _item!.deadline.toUtc());
  }

  static DateTime _fromSeoul(DateTime day, int hour, int minute) =>
      DateTime.utc(day.year, day.month, day.day, hour, minute).subtract(const Duration(hours: 9));

  /// 이 단계에서 덜 적은 것. 버튼에 할 일을 적는다. 다 적었으면 null이다.
  String? _lackOf(_Step step) {
    final departure = _departure.trim(), destination = _destination.trim();
    final hasPlace = _place.text.trim().isNotEmpty;
    return switch (step) {
      _Step.when || _Step.ride when _meetsAt == null => step == _Step.when ? '날짜와 시각을 골라 주세요' : '떠나는 날과 시각을 골라 주세요',
      _Step.when || _Step.ride when _isLate => '지금보다 뒤의 시각을 골라 주세요',
      _Step.when when !hasPlace => '만날 곳을 적어 주세요',
      _Step.ride when !hasPlace => '만나는 곳을 적어 주세요',
      _Step.route when departure.isEmpty || destination.isEmpty => '출발과 도착을 골라 주세요',
      _Step.route when departure == destination => '출발과 도착을 다르게 골라 주세요',
      _Step.seats when _fareAmount > _maxFare => '예상 요금을 다시 확인해 주세요',
      _Step.roles when _isNamingRole && _roleName.text.trim().isNotEmpty => '적은 역할을 더해 주세요',
      _Step.roles when _roles.isEmpty => '역할을 골라 주세요',
      _Step.course when _section == null => '과목을 골라 주세요',
      _Step.words when _title.text.trim().isEmpty => '제목을 적어 주세요',
      _Step.words when _content.text.trim().isEmpty => '소개를 적어 주세요',
      _Step.how when !_type!.isMeeting && _until == null => '언제까지 모을지 골라 주세요',
      _ => null,
    };
  }

  void _redraw([String? _]) => setState(() {});

  void _choose(GatherType type) => setState(() {
    if (type != _type) {
      _isApproval = type.hasRoles;
      _capacity = 4;
    }
    _type = type;
    _at = 0;
  });

  void _close() => context.canPop() ? context.pop() : context.go(_isEditing ? '$gatherPath/${_item!.id}' : gatherPath);

  Future<void> _leave() async {
    if (_busy) return;
    if (_isDirty) {
      final leaves = await askLeave(
        context,
        title: _isEditing ? '저장하지 않고 나갈까요?' : '올리지 않고 나갈까요?',
        message: _isEditing ? '고친 내용이 사라져요.' : '적은 내용이 사라져요.',
      );
      if (!leaves || !mounted) return;
    }
    _close();
  }

  void _back() {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (_at == 0) {
      // 종류를 정해서 들어왔으면 고르는 화면이 없었다
      if (widget.type != null) {
        _leave();
      } else {
        setState(() => _type = null);
      }
      return;
    }
    // 비슷한 글이 없어 건너뛴 단계는 돌아갈 때도 건너뛴다
    setState(() => _at -= _steps[_at - 1] == _Step.similar && _similar.isEmpty ? 2 : 1);
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (_at == _steps.length - 1) return _send();
    if (_steps[_at] != _Step.ride) {
      setState(() => _at++);
      return;
    }
    setState(() => _busy = true);
    var found = const <Gathering>[];
    final asked = await attempt(
      context,
      () async => found = await ref.read(gatherRepositoryProvider).getSimilarTaxis(_destination.trim(), _meetsAt!),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!asked) return;
      _similar = found;
      _at += found.isEmpty ? 2 : 1;
    });
  }

  DateTime get _sentDeadline {
    final old = _item;
    final at = _type!.isMeeting ? _meetsAt! : _fromSeoul(_until!, 23, 59);
    if (old == null) return at;
    // 시간이 지난 글도 다른 내용은 고칠 수 있게, 바꾸지 않은 때는 받은 그대로 보낸다
    final isSame = _type!.isMeeting
        ? seoulTime(old.deadline) == seoulTime(at)
        : DateUtils.isSameDay(seoulTime(old.deadline), _until);
    return isSame ? old.deadline : at;
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final type = _type!, repository = ref.read(gatherRepositoryProvider);
    var id = _item?.id;
    final sent = await attempt(context, () async {
      final draft = GatherDraft(
        type: type,
        title: _title.text.trim(),
        content: _content.text.trim(),
        place: _place.text.trim(),
        isApproval: _isApproval,
        capacity: type.hasRoles ? 1 + _roleTotal : _capacity,
        deadline: _sentDeadline,
        roles: _roles,
        departure: _departure.trim(),
        destination: _destination.trim(),
        fare: _fareAmount == 0 ? null : _fareAmount,
        courseNumber: _courseNumber,
        section: _section,
        isSectionOnly: _isSectionOnly,
      );
      id == null ? id = await repository.create(draft) : await repository.update(id!, draft);
    });
    if (!mounted) return;
    if (!sent) {
      setState(() => _busy = false);
      return;
    }
    AppHaptics.success();
    showNotice(context, _isEditing ? '글을 고쳤어요' : '글을 올렸어요');
    refreshGather(ref, id);
    _isEditing ? _close() : context.pushReplacement('$gatherPath/$id');
  }

  /// 새로 올리지 않고 비슷한 글에 함께 탄다.
  Future<void> _ride(Gathering item) async {
    setState(() => _busy = true);
    final joined = await attempt(context, () => ref.read(gatherRepositoryProvider).join(item.id));
    if (!mounted) return;
    refreshGather(ref, item.id);
    if (!joined) {
      setState(() => _busy = false);
      return;
    }
    AppHaptics.success();
    showNotice(context, '같이 타게 됐어요');
    context.pushReplacement('$gatherPath/${item.id}');
  }

  @override
  Widget build(BuildContext context) {
    final type = _type;
    if (type == null) {
      return BackScaffold(
        title: '글 올리기',
        onBack: _isDirty ? _leave : null,
        body: _TypePicker(onPick: _choose),
      );
    }
    return _isEditing ? _edit() : _ask(type);
  }

  /// 고치기. 물은 것을 모두 한 화면에 둔다.
  Widget _edit() {
    final steps = [
      for (final step in _steps)
        if (step != _Step.similar) step,
    ];
    final lack = steps.map(_lackOf).nonNulls.firstOrNull;
    return BackScaffold(
      title: '글 고치기',
      onBack: _isDirty || _busy ? _leave : null,
      body: _layout(
        children: [
          for (final step in steps)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s20,
              children: [if (step == _Step.roles) MutedText(_subOf(step)!), ..._fieldsOf(step)],
            ),
        ],
        dock: AppButton(label: keepWords(lack ?? '고친 내용 올리기'), onPressed: lack != null || _busy ? null : _send),
      ),
    );
  }

  /// 올리기. 한 화면에 하나씩 묻는다.
  Widget _ask(GatherType type) {
    final step = _steps[_at], isLast = _at == _steps.length - 1;
    final lack = _lackOf(step), sub = _subOf(step);
    return BackScaffold(
      title: type.label,
      onBack: _back,
      body: _layout(
        key: ValueKey(step),
        children: [
          StepBar(step: _at + 2, total: _steps.length + 1),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              Semantics(
                header: true,
                child: Text(keepWords(_titleOf(step)), style: Theme.of(context).textTheme.headlineMedium),
              ),
              if (sub != null) MutedText(sub),
            ],
          ),
          ..._fieldsOf(step),
        ],
        note: isLast ? '${type == GatherType.taxi ? '함께 타는' : '만나서 함께하는'} 일이라 학번, 학과, 이름의 첫 글자를 보여 줘요.' : null,
        dock: AppButton(
          label: keepWords(lack ?? _nextLabel(step, isLast: isLast)),
          neutral: step == _Step.similar,
          onPressed: lack != null || _busy ? null : _next,
        ),
      ),
    );
  }

  String _nextLabel(_Step step, {required bool isLast}) {
    if (isLast) return _busy ? '올리고 있어요' : '올리기';
    return switch (step) {
      _Step.similar => '새로 올리기',
      _Step.roles => '나까지 모두 ${1 + _roleTotal}명 · 다음',
      _Step.when || _Step.ride => '${whenText(_meetsAt!)} · 다음',
      _ => '다음',
    };
  }

  Widget _layout({required List<Widget> children, required Widget dock, String? note, Key? key}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: SingleChildScrollView(
          // 다음 단계는 처음부터 보인다
          key: key,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s20, children: children),
        ),
      ),
      BottomDock(note: note, child: dock),
    ],
  );

  String _titleOf(_Step step) => switch (step) {
    _Step.when => _type == GatherType.meal ? '언제, 어디에서 먹을까요?' : '언제, 어디에서 만날까요?',
    _Step.route => '어디서 어디로 가요?',
    _Step.ride => '언제, 어디에서 만나요?',
    _Step.similar => '비슷한 시각에 같은 곳으로 가는 글이 있어요',
    _Step.seats => '몇 명이 탈까요?',
    _Step.roles => '어떤 사람을 찾아요?',
    _Step.course => '어느 과목의 팀플이에요?',
    _Step.place => '언제, 어디에서 모여요?',
    _Step.words => '어떤 일을 하는지 알려 주세요',
    _Step.how => _type!.hasRoles ? '어떻게 모을까요?' : '몇 명을 어떻게 모을까요?',
  };

  String? _subOf(_Step step) => switch (step) {
    _Step.ride => '일주일 뒤까지 미리 올릴 수 있어요.',
    _Step.similar => '함께 타면 더 빨리 모여요.',
    _Step.seats => '나를 포함해 4명까지 탈 수 있어요.',
    _Step.roles => '역할마다 인원을 정해 주세요. 나까지 모두 ${1 + _roleTotal}명이에요.',
    _Step.course => '학교에서 받은 이번 학기 수강 내역에서 가져왔어요.',
    _Step.place => '아직 정하지 않았으면 비워 두고 모인 뒤에 정해도 돼요.',
    _ => null,
  };

  List<Widget> _fieldsOf(_Step step) => switch (step) {
    _Step.when => [
      _dayTime('날짜', '시각', _maxDays),
      _placeField('만날 곳', _type == GatherType.meal ? '예: 학생회관 1층' : '예: 대양홀 앞 운동장'),
    ],
    _Step.route => _route(),
    _Step.ride => [_dayTime('떠나는 날', '떠나는 시각', _taxiDays), _placeField('만나는 곳', '예: 정문 앞 버스 정류장')],
    _Step.similar => [
      for (final item in _similar)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TaxiRow(item, showsPlace: true),
            AppButton(label: '이 택시 같이 타기', onPressed: _busy ? null : () => _ride(item)),
          ],
        ),
    ],
    _Step.seats => _seats(),
    _Step.roles => _roleFields(),
    _Step.course => _isEditing ? [_sectionSwitch()] : [_courses()],
    _Step.place => [_placeField('모이는 때와 곳 (안 적어도 돼요)', '예: 화·목 19:00 · 온라인')],
    _Step.words => [
      AppTextField(
        label: '제목',
        hint: '예: ${_exampleOf(_type!).title}',
        controller: _title,
        maxLength: 100,
        onChanged: _redraw,
      ),
      AppTextField(
        label: '소개',
        hint: _exampleOf(_type!).content,
        controller: _content,
        minLines: 5,
        maxLines: 10,
        maxLength: 2000,
        onChanged: _redraw,
      ),
    ],
    _Step.how => _how(),
  };

  Widget _dayTime(String dayLabel, String timeLabel, int maxDays) => DayTimeField(
    dayLabel: dayLabel,
    timeLabel: timeLabel,
    maxDays: maxDays,
    day: _day,
    time: _time,
    onDay: (day) => setState(() => _day = day),
    onTime: (time) => setState(() => _time = time),
  );

  Widget _placeField(String label, String hint) =>
      AppTextField(label: label, hint: hint, controller: _place, maxLength: 50, onChanged: _redraw);

  List<Widget> _route() {
    if (_isEditing && _item!.participantCount > 1) {
      return [MutedText('$_departure에서 $_destination까지 가요. 함께 타는 학생이 있어 가는 곳은 바꿀 수 없어요.')];
    }
    return [
      Loadable(
        value: ref.watch(taxiPlacesProvider),
        onRetry: () => ref.invalidate(taxiPlacesProvider),
        errorText: '자주 가는 곳을 불러오지 못했어요',
        builder: (places) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s20,
          children: [
            PickField(
              label: '출발',
              text: _departure.isEmpty ? null : _departure,
              icon: nextPath,
              onTap: () => _pickPlace(places, isDeparture: true),
            ),
            PickField(
              label: '도착',
              text: _destination.isEmpty ? null : _destination,
              icon: nextPath,
              onTap: () => _pickPlace(places, isDeparture: false),
            ),
          ],
        ),
      ),
    ];
  }

  /// 떠날 때는 학교의 곳을, 갈 때는 학교 밖의 곳을 먼저 보인다.
  Future<void> _pickPlace(List<TaxiPlace> places, {required bool isDeparture}) async {
    final picked = await showPlaceSheet(
      context,
      title: isDeparture ? '어디에서 떠나요?' : '어디로 가요?',
      places: [
        for (final place in places)
          if (place.isCampus == isDeparture) place.name,
        for (final place in places)
          if (place.isCampus != isDeparture) place.name,
      ],
      selected: isDeparture ? _departure : _destination,
      hint: isDeparture ? '예: 광진광장' : '예: 잠실역',
      canType: true,
    );
    if (picked != null && mounted) setState(() => isDeparture ? _departure = picked : _destination = picked);
  }

  Widget _peopleRow(int max) {
    final least = _item?.participantCount ?? 0;
    return CountRow(
      label: '모을 인원 (나 포함)',
      name: '모을 인원',
      count: _capacity,
      min: least > 2 ? least : 2,
      max: max,
      onChanged: (count) => setState(() => _capacity = count),
    );
  }

  List<Widget> _seats() {
    final fare = _fareAmount;
    return [
      _peopleRow(_maxTaxi),
      AppTextField(
        label: '예상 요금 (안 적어도 돼요)',
        controller: _fare,
        keyboardType: TextInputType.number,
        inputFormatters: const [_FareFormatter()],
        suffixIcon: Padding(
          padding: const EdgeInsets.only(right: AppSpace.s16),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text('원', style: Theme.of(context).textTheme.bodyMedium),
          ),
        ),
        onChanged: _redraw,
      ),
      if (fare > 0 && fare <= _maxFare) ...[FareShares(fare: fare, capacity: _capacity), const FareNote()],
    ];
  }

  List<Widget> _roleFields() {
    final left = _maxPeople - 1 - _roleTotal, typed = _roleName.text.trim();
    final isTaken = _roles.any((role) => role.name == typed);
    void add(String name) => setState(() => _roles = [..._roles, (name: name, capacity: 1)]);
    final addTyped = typed.isEmpty || isTaken
        ? null
        : () {
            _roleName.clear();
            _isNamingRole = false;
            add(typed);
          };
    return [
      if (_roles.isNotEmpty)
        Column(
          children: [
            for (final (index, role) in _roles.indexed) ...[
              if (index > 0) const Divider(),
              CountRow(
                label: role.name,
                name: role.name,
                count: role.capacity,
                min: 1,
                max: role.capacity + left,
                onChanged: (count) => setState(
                  () => _roles = [for (final it in _roles) it == role ? (name: it.name, capacity: count) : it],
                ),
                onRemove: () => setState(() => _roles = [..._roles.where((it) => it != role)]),
              ),
            ],
          ],
        ),
      if (_roles.length < _maxRoles && left > 0)
        LabeledField(
          label: '역할 더하기',
          child: Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final name in _roleNames)
                if (!_roles.any((role) => role.name == name))
                  AppChip(label: name, selected: false, onTap: () => add(name)),
              AppChip(
                label: '직접 적기',
                selected: _isNamingRole,
                onTap: () => setState(() => _isNamingRole = !_isNamingRole),
              ),
            ],
          ),
        ),
      if (_isNamingRole && _roles.length < _maxRoles && left > 0)
        LabeledField(
          label: '역할 이름',
          // 이름표를 함께 주면 화면 낭독기가 칸과 단추를 하나로 읽어 단추를 누를 수 없다
          child: AppTextField(
            hint: '예: 자료 조사',
            controller: _roleName,
            maxLength: 20,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onChanged: _redraw,
            onSubmitted: (_) => addTyped?.call(),
            // 자판이 올라와도 가리지 않게 칸 안에 둔다
            suffixIcon: TextButton(onPressed: addTyped, child: Text(isTaken ? '이미 있어요' : '더하기')),
          ),
        ),
    ];
  }

  Widget _courses() => Loadable(
    value: ref.watch(courseChatsProvider),
    onRetry: () => ref.invalidate(courseChatsProvider),
    errorText: '내 과목을 불러오지 못했어요',
    builder: (courses) => courses.isEmpty
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MutedText('학교에서 이번 학기 성적과 수강 내역을 받으면 과목을 고를 수 있어요.'),
              AppLinkButton(label: '받으러 가기', arrow: true, onPressed: () => context.push('/study/grades')),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, course) in courses.indexed) ...[
                if (index > 0) const Divider(),
                _CourseRow(
                  name: course.name,
                  section: course.section,
                  isPicked: course.courseNumber == _courseNumber && course.section == _section,
                  onTap: () => setState(() {
                    _courseNumber = course.courseNumber;
                    _section = course.section;
                  }),
                ),
              ],
              const Divider(),
              const SizedBox(height: AppSpace.s12),
              _sectionSwitch(),
              const DetailTip('과제를 대신 해 달라는 글은 학교 규칙을 어기는 일이라 올리면 숨겨요.', padding: EdgeInsets.only(top: AppSpace.s16)),
            ],
          ),
  );

  Widget _sectionSwitch() => AppSwitchRow(
    label: '같은 분반에게만 보이기',
    description: _isSectionOnly
        ? '${_section == null ? '같은 분반' : '$_section분반'} 학생만 이 글을 볼 수 있어요'
        : '이 과목을 듣지 않는 학생도 볼 수 있어요',
    value: _isSectionOnly,
    padding: EdgeInsets.zero,
    onChanged: (isOn) => setState(() => _isSectionOnly = isOn),
  );

  List<Widget> _how() {
    final type = _type!, at = _meetsAt;
    return [
      if (!type.hasRoles) _peopleRow(_maxPeople),
      if (!_isEditing)
        OptionCards([
          (
            title: '바로 참여',
            hint: '누르면 바로 들어와요',
            isSelected: !_isApproval,
            onTap: () => setState(() => _isApproval = false),
          ),
          (
            title: '지원받아 고르기',
            hint: '한마디를 보고 골라요',
            isSelected: _isApproval,
            onTap: () => setState(() => _isApproval = true),
          ),
        ]),
      if (!type.isMeeting)
        PickField(
          label: '언제까지 모을까요?',
          text: _until == null ? null : monthDay(_until!),
          icon: calendarPath,
          onTap: () async {
            final picked = await pickDay(context, _until, maxDays: _maxDays);
            if (picked != null && mounted) setState(() => _until = picked);
          },
        )
      else if (at != null)
        MutedText('${whenText(at)}${_time!.minute == 0 ? '가' : '이'} 지나면 모집을 마쳐요.'),
    ];
  }
}

/// 가장 먼저 묻는 종류.
class _TypePicker extends StatelessWidget {
  const _TypePicker({required this.onPick});

  final ValueChanged<GatherType> onPick;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      children: [
        Padding(
          padding: _side.copyWith(bottom: AppSpace.s12),
          child: Semantics(header: true, child: Text('무엇을 같이 할까요?', style: textTheme.headlineMedium)),
        ),
        for (final (index, type) in GatherType.values.indexed) ...[
          if (index > 0) const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
          MergeSemantics(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: () {
                  AppHaptics.select();
                  onPick(type);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
                  child: Row(
                    spacing: AppSpace.s16,
                    children: [
                      LineIcon(type.icon, size: 28),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(type.label, style: textTheme.titleLarge),
                            Text(keepWords(type.hint), style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                      LineIcon(nextPath, size: 20, color: context.colors.fgSubtle),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 이번 학기에 듣는 과목 하나.
class _CourseRow extends StatelessWidget {
  const _CourseRow({required this.name, required this.section, required this.isPicked, required this.onTap});

  final String name;
  final String section;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isPicked,
        child: InkWell(
          onTap: () {
            AppHaptics.select();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(keepWords(name), style: textTheme.bodyLarge),
                      Text('$section분반', style: textTheme.bodyMedium),
                    ],
                  ),
                ),
                PickMark(isPicked: isPicked),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _digitsText(String text) {
  final digits = text.replaceAll(RegExp(r'\D'), '');
  return digits.isEmpty ? '' : commaText(int.parse(digits));
}

/// 숫자만 받고 세 자리마다 쉼표를 찍는다.
class _FareFormatter extends TextInputFormatter {
  const _FareFormatter();

  // 백만 원을 넘으면 까닭을 알려 줄 수 있게 한 자리 더 받는다
  static const _maxDigits = 7;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.replaceAll(RegExp(r'\D'), '').length > _maxDigits) return oldValue;
    final text = _digitsText(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
