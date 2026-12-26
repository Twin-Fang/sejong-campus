import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/image_viewer.dart' show saveFile;
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/content_menu.dart' show morePath;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/event.dart';
import '../../event_providers.dart';
import '../event_labels.dart';
import '../widgets/event_gone.dart';
import '../widgets/event_people.dart';

const _pollInterval = Duration(seconds: 10);

enum _Action { edit, download, cancel }

/// 운영진의 신청 현황과 현장 확인. 보고 있는 동안에만 다시 읽는다.
/// 보는 사람이 운영진 몇 명뿐이라 신청을 받는 데 부담이 되지 않는다.
class EventManagePage extends ConsumerStatefulWidget {
  const EventManagePage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<EventManagePage> createState() => _EventManagePageState();
}

class _EventManagePageState extends ConsumerState<EventManagePage> {
  EventStatus? _status;
  Object? _failure;
  bool _busy = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(_pollInterval, (_) {
      final isShown = WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      if (isShown && (ModalRoute.of(context)?.isCurrent ?? true)) _refresh();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final status = await ref.read(eventRepositoryProvider).getStatus(widget.id);
      if (mounted) setState(() => _status = status);
    } catch (error) {
      if (mounted) setState(() => _failure = error);
    }
  }

  /// 다른 화면에서 고치거나 찍고 돌아왔다.
  void _refreshAll() {
    _refresh();
    ref.invalidate(eventPeopleProvider);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    await attempt(context, action);
    if (!mounted) return;
    setState(() => _busy = false);
    _refreshAll();
  }

  Future<void> _pass(EventStatus status) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '다음 순번 ${status.passable}명에게 넘길까요?',
      message: '${status.late > 0 ? '늦은 사람은 더 받을 수 없어요. ' : ''}새로 받는 사람에게 10분 안에 오라고 알려요.',
      confirmLabel: '넘기기',
    );
    if (!confirmed) return;
    await _run(() async {
      final promoted = await ref.read(eventRepositoryProvider).pass(widget.id);
      if (mounted) showNotice(context, '다음 순번 $promoted명에게 알렸어요');
    });
  }

  Future<void> _cancel() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '행사를 취소할까요?',
      message: '신청한 학생에게 알려요. 취소하면 되돌릴 수 없어요.',
      confirmLabel: '행사 취소하기',
    );
    if (!confirmed) return;
    await _run(() async {
      await ref.read(eventRepositoryProvider).cancel(widget.id);
      if (mounted) showNotice(context, '행사를 취소했어요');
    });
  }

  Future<void> _more(EventSummary event, {required bool isOver}) async {
    final action = await showChoiceSheet<_Action>(
      context,
      title: event.name,
      choices: [
        if (!isOver) (value: _Action.edit, label: '행사 고치기', detail: null),
        (value: _Action.download, label: '명단 받기', detail: '이름과 학과, 상태를 엑셀로 열 수 있어요'),
        if (!isOver) (value: _Action.cancel, label: '행사 취소하기', detail: null),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.edit:
        await context.push('/events/${widget.id}/edit');
      case _Action.download:
        await _run(() async {
          final bytes = await ref.read(eventRepositoryProvider).downloadPeople(widget.id);
          if (mounted) await saveFile(context, (name: '행사 명단.csv', contentType: 'text/csv', bytes: bytes));
        });
      case _Action.cancel:
        await _cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _status, failure = _failure;
    if (status == null) {
      return BackScaffold(
        title: '신청 현황',
        body: failure == null
            ? const SkeletonSections()
            : failure is AppException && failure.statusCode == 403
            ? const EventGone(title: '이 행사를 맡은 운영진만 볼 수 있어요', message: '신청할 수 있는 행사를 찾아보세요.')
            : isEventGone(failure)
            ? const EventGone()
            : MessageView.error(
                failure,
                title: '신청 현황을 불러오지 못했어요',
                onRetry: () {
                  setState(() => _failure = null);
                  _refresh();
                },
              ),
      );
    }
    final event = status.event;
    final isOver = event.canceled || !event.times.receiveEndsAt.isAfter(status.serverTime);
    return RefetchOnReturn(
      path: '/events/${widget.id}/manage',
      onReturn: _refreshAll,
      child: BackScaffold(
        title: event.name,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.s8),
            child: IconButton(
              tooltip: '행사 더 보기',
              onPressed: _busy ? null : () => _more(event, isOver: isOver),
              icon: const LineIcon(morePath, size: 20),
            ),
          ),
        ],
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(eventPeopleProvider);
                  await _refresh();
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(bottom: AppSpace.s24),
                  children: [
                    _Head(status),
                    const SectionGap(),
                    if (status.passable > 0 && !isOver) ...[
                      _Seats(status, onPass: _busy ? null : () => _pass(status)),
                      const SectionGap(),
                    ],
                    EventPeople(eventId: widget.id, isClosed: event.canceled, onDone: _refresh),
                  ],
                ),
              ),
            ),
            if (!isOver)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
                child: AppButton(label: '현장 확인하기', onPressed: () => context.push('/events/${widget.id}/check-in')),
              ),
          ],
        ),
      ),
    );
  }
}

/// 몇 명이 받았는지와 신청 현황.
class _Head extends StatelessWidget {
  const _Head(this.status);

  final EventStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final event = status.event, received = status.received;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s4,
        children: [
          Text(keepWords(stageText(event, status.serverTime)), style: textTheme.bodyMedium),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: keepWords('${peopleText(event.capacity)} 중 ')),
                TextSpan(
                  text: keepWords(peopleText(received)),
                  style: TextStyle(color: colors.fgBrand),
                ),
                TextSpan(text: keepWords('\u2060이 받았어요')),
              ],
            ),
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpace.s8),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: (received / event.capacity).clamp(0, 1),
              minHeight: AppSpace.s8,
              color: colors.fgBrand,
              backgroundColor: colors.bgNeutralWeak,
              borderRadius: BorderRadius.circular(AppRadius.r1),
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          BigNumbers([
            (label: '신청', value: commaText(status.applied)),
            (label: '아직 안 옴', value: commaText(status.notArrived)),
            (label: '다음 순번', value: commaText(status.waiting)),
          ]),
        ],
      ),
    );
  }
}

/// 늦었거나 빈 자리를 다음 순번에게 넘긴다.
class _Seats extends StatelessWidget {
  const _Seats(this.status, {required this.onPass});

  final EventStatus status;
  final VoidCallback? onPass;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (:late, :openSeats, :passable) = (late: status.late, openSeats: status.openSeats, passable: status.passable);
    final seats = late > 0 && openSeats > 0
        ? '늦은 $late명과 빈자리 $openSeats개를'
        : late > 0
        ? '늦은 $late명을'
        : '빈자리 $openSeats개를';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
      child: Row(
        spacing: AppSpace.s12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(keepWords('$seats 다음 순번에게 넘기기'), style: textTheme.bodyLarge),
                Text(keepWords('지금 넘기면 $passable명이 새로 받을 수 있어요'), style: textTheme.bodyMedium),
              ],
            ),
          ),
          AppButton(label: '넘기기', neutral: true, compact: true, onPressed: onPass),
        ],
      ),
    );
  }
}
