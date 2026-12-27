import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/bright_screen.dart';
import '../../../../core/widgets/qr_code.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/event.dart';
import '../../event_providers.dart';
import '../event_labels.dart';

const _renewAt = .7;
const _retryAfter = Duration(seconds: 3);
const _qrSize = 220.0;

/// 현장에서 보여 주는 당첨 화면. QR은 끝나기 전에 새로 받고, 받지 못해 시간이 지나면 가린다.
/// 앱이 뒤로 가면 QR을 버리고, 다시 보일 때 새로 받는다.
class EventPass extends ConsumerStatefulWidget {
  const EventPass(this.event, {super.key, required this.now, required this.onGone});

  final CampusEvent event;
  final DateTime now;

  /// 받았거나 순번이 넘어가 QR이 없어졌다.
  final VoidCallback onGone;

  @override
  ConsumerState<EventPass> createState() => _EventPassState();
}

class _EventPassState extends ConsumerState<EventPass> {
  EventTicket? _ticket;
  String? _code;
  bool _failed = false;
  bool _isShown = true;
  int _turn = 0;
  Timer? _renew, _expire;
  late final _lifecycle = AppLifecycleListener(onHide: _onHide, onShow: _onShow);

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _renew?.cancel();
    _expire?.cancel();
    super.dispose();
  }

  void _onHide() {
    _isShown = false;
    _turn++;
    _renew?.cancel();
    _expire?.cancel();
    setState(() => _code = null);
  }

  void _onShow() {
    _isShown = true;
    _load();
  }

  Future<void> _load() async {
    _renew?.cancel();
    final mine = ++_turn;
    // 답이 오는 데 걸린 시간만큼 QR의 남은 시간이 줄어든다
    final asked = Stopwatch()..start();
    try {
      final ticket = await ref.read(eventRepositoryProvider).getTicket(widget.event.summary.id);
      if (!mounted || !_isShown || mine != _turn) return;
      final left = ticket.life - asked.elapsed;
      _expire?.cancel();
      _expire = Timer(left, () => setState(() => _code = null));
      _renew = Timer(left * _renewAt, _load);
      setState(() {
        _ticket = ticket;
        _code = left > Duration.zero ? ticket.code : null;
        _failed = false;
      });
    } catch (error) {
      if (!mounted || !_isShown || mine != _turn) return;
      if (error is AppException && (error.statusCode ?? 500) < 429) return widget.onGone();
      _renew = Timer(_retryAfter, _load);
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final event = widget.event, ticket = _ticket;
    final white = textTheme.bodyMedium?.copyWith(color: AppColors.onSolid);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s24),
      decoration: BoxDecoration(color: context.colors.fgBrand, borderRadius: BorderRadius.circular(AppRadius.r6)),
      child: Column(
        spacing: AppSpace.s8,
        children: [
          Text(keepWords(event.summary.name), textAlign: TextAlign.center, style: white),
          Semantics(
            header: true,
            child: Text(
              keepWords(event.resultAt == null ? '${event.entry!.number}번째로 신청했어요' : '당첨됐어요'),
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(color: AppColors.onSolid),
            ),
          ),
          const SizedBox(height: AppSpace.s4),
          Container(
            padding: const EdgeInsets.all(AppSpace.s12),
            decoration: BoxDecoration(color: AppColors.onSolid, borderRadius: BorderRadius.circular(AppRadius.r4)),
            child: switch (_code) {
              final code? => BrightScreen(child: QrCode(code, label: '현장에서 보여 줄 QR')),
              _ when _failed => SizedBox.square(
                dimension: _qrSize,
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(keepWords('연결되면 QR이 다시 나와요'), textAlign: TextAlign.center, style: textTheme.bodyLarge),
                  ),
                ),
              ),
              _ => const Skeleton(width: _qrSize, height: _qrSize),
            },
          ),
          const SizedBox(height: AppSpace.s4),
          if (ticket == null)
            const Skeleton(width: 160, height: 24)
          else
            Text(
              keepWords([ticket.name, ticket.department].where((it) => it.isNotEmpty).join(' · ')),
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(color: AppColors.onSolid),
            ),
          Text(
            keepWords('지금 ${secondsText(widget.now)} · QR은 계속 바뀌어요'),
            textAlign: TextAlign.center,
            style: white?.copyWith(fontWeight: AppFont.semibold, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}
