import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../router/locations.dart';
import '../../../classroom/presentation/widgets/slot_picker.dart';
import '../../../intro/presentation/widgets/guest_view.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/space.dart';
import '../providers/space_data_providers.dart';
import '../space_labels.dart';
import '../widgets/space_apply_view.dart';
import '../widgets/space_done_view.dart';
import '../widgets/space_head.dart';
import '../widgets/space_table.dart';

const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 스터디룸이나 S-Lounge의 빈 시간 표. 고르고, 신청하고, 완료 화면까지 이 안에서 바뀐다. 빈 시간은 로그인하지 않아도 본다.
class SpacePage extends ConsumerStatefulWidget {
  const SpacePage({super.key, required this.kind});

  final SpaceKind kind;

  @override
  ConsumerState<SpacePage> createState() => _SpacePageState();
}

class _SpacePageState extends ConsumerState<SpacePage> {
  late final AppLifecycleListener _lifecycle;
  DateTime? _date;

  /// 고른 칸. hours는 이어진 한 칸이나 두 칸이 시작하는 시다.
  ({String roomId, List<int> hours})? _pick;
  SpaceSlot? _applying;
  ({SpaceReservation reservation, List<Companion> companions})? _done;

  SpaceKind get _kind => widget.kind;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshDays);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  // 자정을 넘긴 화면을 다시 보면 날짜를 새로 받는다
  void _refreshDays() {
    final first = ref.read(spaceDaysProvider(_kind)).value?.firstOrNull;
    if (first != null && daysLeft(first.date) != 0) ref.invalidate(spaceDaysProvider(_kind));
  }

  void _back() {
    setState(() => _applying = null);
    // 그사이 예약됐을 수 있어 다시 받는다
    ref.invalidate(spaceRoomsProvider);
  }

  void _press(SpaceRoom room, int hour, List<int> held) {
    final List<int> hours;
    if (held.contains(hour)) {
      hours = held.where((it) => it != hour).toList();
    } else if (held.length == 1 && (held.first - hour).abs() == 1) {
      hours = [held.first, hour]..sort();
    } else {
      hours = [hour];
    }
    setState(() => _pick = (roomId: room.id, hours: hours));
  }

  /// 처음에는 아직 닫지 않은 가장 가까운 날을 보인다.
  SpaceDay? _shownDay(List<SpaceDay> days) {
    final open = days.where((day) => day.state != SpaceDayState.closed);
    final now = seoulNow();
    return open.where((day) => day.date == _date).firstOrNull ??
        open
            .where((day) => day.closes == null || day.date.add(Duration(hours: day.closes!)).isAfter(now))
            .firstOrNull ??
        open.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final done = _done, applying = _applying;
    if (done != null) {
      return BackScaffold(
        title: spaceTitle,
        body: SpaceDoneView(reservation: done.reservation, companions: done.companions),
      );
    }
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    if (applying != null) {
      return BackScaffold(
        title: spaceTitle,
        onBack: _back,
        // 신청하다가 로그인이 풀렸으면 로그인을 열고, 마치면 고른 시간으로 돌아온다
        body: loggedIn
            ? SpaceApplyView(
                slot: applying,
                onBack: _back,
                onReserved: (reservation, companions) =>
                    setState(() => _done = (reservation: reservation, companions: companions)),
              )
            : const GuestView(GuestTab.classrooms),
      );
    }

    final days = ref.watch(spaceDaysProvider(_kind));
    final day = _shownDay(days.value ?? const []);
    final rooms = day?.state == SpaceDayState.open ? ref.watch(spaceRoomsProvider((_kind, day!.date))) : null;
    final loading = days.isLoading || (rooms?.isLoading ?? false);
    final error = loading ? null : days.error ?? rooms?.error;
    final found = loading || error != null ? const <SpaceRoom>[] : rooms?.value ?? const <SpaceRoom>[];

    // 그사이 막힌 칸은 고른 것에서 뺀다
    final pick = _pick;
    final room = found.where((it) => it.id == pick?.roomId).firstOrNull;
    final hours = room != null && pick!.hours.every(room.free.contains) ? pick.hours : const <int>[];
    final slot = room == null || hours.isEmpty
        ? null
        : (kind: _kind, room: room, date: day!.date, start: hours.first, hours: hours.length);

    return BackScaffold(
      title: spaceTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: AppSpace.s32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SpaceHead(_kind == SpaceKind.study ? studyPath : loungePath),
                  // 일주일 내내 예약 없이 쓰거나 쉬면 고를 날이 없다
                  if (days.value?.any((it) => it.state == SpaceDayState.open) ?? false)
                    DayStrip(
                      days: [for (final it in days.value!) (date: it.date, closed: it.state == SpaceDayState.closed)],
                      selected: day!.date,
                      onChanged: (date) => setState(() {
                        _date = date;
                        _pick = null;
                      }),
                    ),
                  const SizedBox(height: AppSpace.s24),
                  if (loading)
                    const _Loading()
                  else if (error != null)
                    _Message(
                      '빈 방을 불러오지 못했어요',
                      child: SectionFailed(
                        errorMessageOf(error),
                        onRetry: () => ref.invalidate(days.hasError ? spaceDaysProvider : spaceRoomsProvider),
                      ),
                    )
                  else
                    ..._times(day, found, room?.id, hours),
                ],
              ),
            ),
          ),
          if (slot != null)
            _PickBar(
              slot: slot,
              label: loggedIn ? '이 시간으로 신청하기' : '로그인하고 신청하기',
              // 로그인을 마치면 고른 칸이 그대로인 이 화면으로 돌아온다
              onPressed: () => loggedIn ? setState(() => _applying = slot) : context.push(loginLocation()),
            ),
        ],
      ),
    );
  }

  List<Widget> _times(SpaceDay? day, List<SpaceRoom> rooms, String? roomId, List<int> hours) {
    final isStudy = _kind == SpaceKind.study;
    if (day == null) {
      return [
        _Message('이번 주에는 쉬어요', child: MutedText('${_kind.label}${isStudy ? '을' : '를'} 여는 날이 되면 여기에서 예약할 수 있어요.')),
      ];
    }
    if (day.state == SpaceDayState.freeUse) {
      return [
        _Message(
          '지금은 예약하지 않고 쓸 수 있어요',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s20,
            children: [
              MutedText('방학에는 ${_kind.label}를 자유롭게 써요. 학술정보원 ${_kind.floor}층으로 바로 가면 돼요.'),
              AppButton(label: '예약할 스터디룸 찾기', neutral: true, onPressed: () => context.replace(studyPath)),
            ],
          ),
        ),
      ];
    }
    final openHours = MutedText('${day.vacation ? '방학에는 평일' : '이날은'} ${day.opens}시부터 ${day.closes}시까지 열어요.');
    final readable = rooms.where((room) => !room.unread).toList();
    final unread = rooms.where((room) => room.unread).map((room) => spaceLabel(_kind, room.name));
    return [
      if (readable.every((room) => room.free.isEmpty))
        _Message(
          '다른 날짜를 골라 보세요',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [MutedText('이날은 빌릴 수 있는 ${_kind.label}${isStudy ? '이' : '가'} 없어요.'), openHours],
          ),
        )
      else ...[
        _Message(
          '빈 칸을 눌러 시간을 골라요',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [openHours, const MutedText('이어진 칸을 하나 더 누르면 2시간을 쓸 수 있어요.')],
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        SpaceTable(
          kind: _kind,
          day: day,
          rooms: readable,
          roomId: roomId,
          hours: hours,
          onPress: (room, hour) => _press(room, hour, room.id == roomId ? hours : const []),
        ),
      ],
      if (unread.isNotEmpty) _Note('빈 시간을 불러오지 못한 방이 있어요. 잠시 뒤 다시 확인해 주세요: ${unread.join(', ')}'),
      if (!isStudy) const _Note('SL7은 예약하지 않고 쓸 수 있어요.'),
    ];
  }
}

class _Message extends StatelessWidget {
  const _Message(this.title, {required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _side,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        Text(keepWords(title), style: Theme.of(context).textTheme.titleLarge),
        child,
      ],
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0), child: MutedText(text));
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Semantics(
    label: '불러오고 있어요',
    child: const Padding(
      padding: _side,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s12,
        children: [
          SkeletonLine(.6, height: 22),
          SkeletonLine(.8),
          Skeleton(height: 44, radius: AppRadius.r2),
          Skeleton(height: 44, radius: AppRadius.r2),
          Skeleton(height: 44, radius: AppRadius.r2),
        ],
      ),
    ),
  );
}

/// 고른 시간과 신청하는 버튼. 화면 아래에 붙는다.
class _PickBar extends StatelessWidget {
  const _PickBar({required this.slot, required this.label, required this.onPressed});

  final SpaceSlot slot;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final room = slot.room;
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.strokeWeak)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(spaceLabel(slot.kind, room.name), style: textTheme.titleLarge),
                MutedText('${spaceTimeLabel(slot)} · ${room.minPeople}~${room.maxPeople}명'),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s10),
          AppButton(label: label, onPressed: onPressed),
        ],
      ),
    );
  }
}
