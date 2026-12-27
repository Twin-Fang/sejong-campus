import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/qr_scanner.dart';
import '../../domain/entities/event.dart';
import '../../event_providers.dart';
import '../widgets/checked_person.dart';

// 카메라는 비추고 있는 QR을 1초에 몇 번씩 되풀이해서 읽는다. 이만큼 안 보이다가 다시 보이면 새로 찍은 것이다
const _sameScanGap = Duration(seconds: 2);

/// 현장에서 당첨 QR을 찍어 확인한다.
class EventCheckInPage extends ConsumerStatefulWidget {
  const EventCheckInPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<EventCheckInPage> createState() => _EventCheckInPageState();
}

class _EventCheckInPageState extends ConsumerState<EventCheckInPage> {
  EventCheckIn? _done;
  Object? _failure;
  ({int received, int capacity})? _count;
  bool _busy = false;

  /// 마지막으로 읽은 글과, 그 글이 마지막으로 보인 뒤 흐른 시간.
  String? _last;
  final _sinceLast = Stopwatch();

  Future<void> _read(String text) async {
    final isSame = text == _last && _sinceLast.elapsed < _sameScanGap;
    if (text == _last) _sinceLast.reset();
    if (_busy || isSame) return;
    _last = text;
    _sinceLast
      ..reset()
      ..start();
    setState(() => _busy = true);
    try {
      final done = await ref.read(eventRepositoryProvider).checkInByCode(widget.id, text);
      if (!mounted) return;
      done.alreadyReceived ? AppHaptics.error() : AppHaptics.success();
      setState(() {
        _done = done;
        _failure = null;
        _count = (received: done.received, capacity: done.capacity);
      });
    } catch (error) {
      if (!mounted) return;
      AppHaptics.error();
      setState(() {
        _done = null;
        _failure = error;
      });
      // 서버에 닿지 못했으면 비추고 있는 QR을 다시 보낸다
      if (error is AppException && (error.statusCode ?? 500) >= 429) _last = null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final done = _done, failure = _failure, count = _count;
    return BackScaffold(
      title: '현장 확인',
      actions: [
        if (count != null)
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.s20),
            child: Text(
              '${count.received} / ${count.capacity}',
              semanticsLabel: '${count.capacity}명 가운데 ${count.received}명이 받았어요',
              style: textTheme.bodyLarge,
            ),
          ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: QrScanner(hint: '당첨 화면의 QR을 맞춰 주세요', failedMessage: '이름으로 찾아서 확인할 수 있어요.', onRead: _read),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s12,
              children: [
                if (done != null) CheckedPerson(done),
                if (failure != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      keepWords(errorMessageOf(failure)),
                      style: textTheme.bodyLarge?.copyWith(color: context.colors.fgCritical, fontWeight: AppFont.bold),
                    ),
                  ),
                if (done != null || failure == null)
                  Text(
                    keepWords(switch (done) {
                      null => '당첨된 학생의 화면에 있는 QR을 찍으면 바로 확인해요.',
                      (alreadyReceived: true, person: _, received: _, capacity: _) => '한 사람에 하나만 줄 수 있어요.',
                      _ => '다음 사람의 QR을 비춰 주세요.',
                    }),
                    style: textTheme.bodyMedium,
                  ),
                AppButton(
                  label: '이름으로 찾기',
                  neutral: true,
                  onPressed: () =>
                      context.canPop() ? context.pop() : context.pushReplacement('/events/${widget.id}/manage'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
