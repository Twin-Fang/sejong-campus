import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/event.dart';
import '../../event_providers.dart';
import '../event_labels.dart';
import '../providers/event_provider.dart';
import '../widgets/event_facts.dart';
import '../widgets/event_gone.dart';
import '../widgets/event_pass.dart';
import '../widgets/event_state_panel.dart';

const _alarmBefore = Duration(minutes: 10);

/// 행사 하나. 여는 시각까지 기다리고, 신청하고, 결과와 당첨 화면을 본다. 알림을 누르면 여는 화면이다.
class EventPage extends ConsumerStatefulWidget {
  const EventPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<EventPage> createState() => _EventPageState();
}

class _EventPageState extends ConsumerState<EventPage> {
  late final _provider = eventProvider(widget.id);

  /// 방금 당첨됐으면 순번을 먼저 보이고 누를 때 QR을 받는다. 여는 순간 요청이 두 배로 늘지 않는다.
  bool _isFresh = false;
  bool _busy = false;

  Future<void> _apply() async {
    _isFresh = true;
    final done = await ref.read(_provider.notifier).apply();
    if (!mounted) return;
    // 다음 순번이었다가 나중에 자리가 나면 바로 QR을 보인다
    _isFresh = ref.read(_provider).event?.entry?.state == EntryState.won;
    done ? AppHaptics.success() : AppHaptics.error();
  }

  /// 바꾸는 요청을 보내고 행사를 다시 읽는다.
  Future<void> _change(Future<void> Function() action, String doneMessage) async {
    if (_busy) return;
    setState(() => _busy = true);
    final done = await attempt(context, action);
    if (!mounted) return;
    await ref.read(_provider.notifier).refresh();
    if (!mounted) return;
    setState(() => _busy = false);
    if (done) showNotice(context, doneMessage);
  }

  Future<void> _leave({required bool isWon}) async {
    final confirmed = await showConfirmDialog(
      context,
      title: isWon ? '못 가게 됐어요?' : '신청을 취소할까요?',
      message: isWon ? '신청을 취소하면 자리는 다음 순번에게 가요. 이 행사에 다시 신청할 수는 없어요.' : '취소하면 이 행사에 다시 신청할 수 없어요.',
      confirmLabel: '신청 취소하기',
    );
    if (!confirmed || !mounted) return;
    await _change(() => ref.read(eventRepositoryProvider).cancelEntry(widget.id), '신청을 취소했어요');
  }

  void _setAlarm(bool on) => _change(
    () => ref.read(eventRepositoryProvider).setAlarm(widget.id, on),
    on ? '열리기 10분 전에 알려 드릴게요' : '여는 알림을 껐어요',
  );

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(_provider), event = view.event, now = view.now;
    if (event == null) {
      return BackScaffold(
        body: view.failure == null
            ? const SkeletonDetail(facts: 4)
            : isEventGone(view.failure)
            ? const EventGone()
            : MessageView.error(view.failure!, title: '행사를 불러오지 못했어요', onRetry: ref.read(_provider.notifier).retry),
      );
    }
    final entry = event.entry, times = event.summary.times;
    final isOpen = times.receiveEndsAt.isAfter(now) && !event.summary.canceled;
    final isWon = entry?.state == EntryState.won && isOpen;
    final showsPass = isWon && !_isFresh;
    return BackScaffold(
      // 신청하기 전에는 이름을 내용에서 크게 보인다
      title: entry == null ? null : event.summary.name,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpace.s24),
              children: showsPass ? _pass(event, now) : _detail(event, now),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s8,
              children: showsPass
                  ? [AppButton(label: '못 가게 됐어요', neutral: true, onPressed: _busy ? null : () => _leave(isWon: true))]
                  : isWon
                  ? [AppButton(label: '당첨 화면 보기', onPressed: () => setState(() => _isFresh = false))]
                  : entry == null && !event.summary.canceled && times.closesAt.isAfter(now)
                  ? _applyDock(event, view)
                  : isOpen && (entry?.state == EntryState.waiting || entry?.state == EntryState.applied)
                  ? [
                      AppButton(
                        label: entry!.state == EntryState.waiting ? '그만 기다리기' : '신청 취소하기',
                        neutral: true,
                        onPressed: _busy ? null : () => _leave(isWon: false),
                      ),
                    ]
                  : [
                      AppButton(
                        label: '다른 행사 보기',
                        neutral: true,
                        onPressed: () => context.canPop() ? context.pop() : context.pushReplacement('/events'),
                      ),
                    ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _pass(CampusEvent event, DateTime now) {
    final receiveBy = event.entry!.receiveBy;
    final textTheme = Theme.of(context).textTheme;
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
        child: EventPass(event, now: now, onGone: ref.read(_provider.notifier).refresh),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s8,
          children: [
            Semantics(header: true, child: Text(keepWords('현장에서 이 화면을 보여 주세요'), style: textTheme.titleLarge)),
            EventFacts(event, now: now),
            Text(
              keepWords(
                receiveBy == null
                    ? '받는 시간이 끝나기 전에 와 주세요.'
                    : receiveBy.isBefore(now)
                    ? '정한 시간이 지났어요. 아직 다음 순번에게 넘기지 않았으면 받을 수 있어요.'
                    : '${shortAt(receiveBy, now)}까지 오지 않으면 다음 순번에게 넘어가요.',
              ),
              style: textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _detail(CampusEvent event, DateTime now) {
    final textTheme = Theme.of(context).textTheme;
    final summary = event.summary;
    return [
      if (event.entry == null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(keepWords('${summary.hostName} · ${summary.methodLabel}'), style: textTheme.bodyMedium),
              Semantics(header: true, child: Text(keepWords(summary.name), style: textTheme.headlineMedium)),
            ],
          ),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s28),
        child: EventStatePanel(event, now: now),
      ),
      const SectionGap(),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s12,
          children: [
            EventFacts(event, now: now, full: true),
            if (event.description case final description?) Text(keepWords(description), style: textTheme.bodyLarge),
          ],
        ),
      ),
    ];
  }

  /// 신청 버튼. 여는 시각이 되면 스스로 열린다.
  List<Widget> _applyDock(CampusEvent event, EventView view) {
    final CampusEvent(:eligibility, :resultAt, :alarm, summary: EventSummary(:times, :methodLabel)) = event;
    final now = view.now, isOk = eligibility == Eligibility.ok, opened = !times.opensAt.isAfter(now);
    final textTheme = Theme.of(context).textTheme;
    final label = !isOk
        ? '신청 대상이 아니에요'
        : view.isApplying
        ? '신청하고 있어요'
        : !opened
        ? '${shortAt(times.opensAt, now)}에 열려요'
        : resultAt != null
        ? '$methodLabel 신청하기'
        : '신청하기';
    return [
      if (!isOk)
        Text(
          keepWords(
            eligibility == Eligibility.department
                ? '이 행사는 정해진 학과만 신청할 수 있어요.'
                : '이 행사는 ${event.leaveAllowed ? '재학생과 휴학생' : '재학생'}만 신청할 수 있어요.',
          ),
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium,
        ),
      if (view.problem case final problem? when !view.isApplying)
        Semantics(
          liveRegion: true,
          child: Text(
            keepWords(problem),
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: context.colors.fgCritical, fontWeight: AppFont.semibold),
          ),
        ),
      AppButton(label: label, onPressed: opened && isOk && !view.isApplying ? _apply : null),
      if (isOk && times.opensAt.difference(now) > _alarmBefore)
        AppButton(
          label: alarm ? '여는 알림을 받고 있어요' : '여는 알림 받기',
          neutral: true,
          onPressed: _busy ? null : () => _setAlarm(!alarm),
        ),
    ];
  }
}
