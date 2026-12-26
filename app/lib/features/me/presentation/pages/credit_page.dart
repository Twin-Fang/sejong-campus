import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../domain/entities/credit.dart';
import '../../domain/entities/mission.dart';
import '../../me_providers.dart';
import '../providers/me_data_providers.dart';
import '../widgets/detail_layout.dart';
import '../widgets/mission_view.dart';

const _coinPath =
    'M5 7a7 3 0 1 0 14 0a7 3 0 1 0-14 0M5 7v5c0 1.7 3.1 3 7 3s7-1.3 7-3V7M5 12v5c0 1.7 3.1 3 7 3s7-1.3 7-3v-5';

/// 크레딧: 남은 양, 오늘의 미션, 받고 쓴 내역.
class CreditPage extends ConsumerStatefulWidget {
  const CreditPage({super.key});

  @override
  ConsumerState<CreditPage> createState() => _CreditPageState();
}

class _CreditPageState extends ConsumerState<CreditPage> {
  // 둘째 쪽부터의 내역. 첫 쪽은 creditProvider에 있다
  List<CreditEntry> _older = const [];
  int _pages = 1;
  bool _busy = false;
  bool _claiming = false;

  @override
  void initState() {
    super.initState();
    // 내 정보 탭이 받아 둔 값이 남아 있을 수 있어 열 때 다시 받는다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(creditProvider);
      ref.invalidate(missionsProvider);
    });
  }

  Future<void> _claim(String? id) async {
    // 버튼이 꺼지기 전에 연달아 누른 것은 버린다
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      final amount = await ref.read(meRepositoryProvider).claimMission(id);
      if (!mounted) return;
      if (amount > 0) AppHaptics.success();
      amount > 0
          ? showNotice(context, '${commaText(amount)} 크레딧을 받았어요.')
          : showNotice(context, '이미 받았거나 끝난 미션이에요.', kind: NoticeKind.undone);
      // 남은 크레딧, 내역, 머리줄, 미션을 다시 받는다
      ref.invalidate(meProvider);
      ref.invalidate(creditProvider);
      ref.invalidate(missionsProvider);
      // 받은 미션의 버튼이 바뀐 뒤에 다시 누를 수 있게 한다. 다시 받지 못한 것은 그 구역이 알린다
      await ref.read(missionsProvider.future).then<void>((_) {}, onError: (_) {});
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (mounted) setState(() => _claiming = false);
  }

  Future<void> _more() async {
    setState(() => _busy = true);
    final first = ref.read(creditProvider).value;
    try {
      final credit = await ref.read(meRepositoryProvider).getCredit(_pages);
      if (!mounted) return;
      // 받는 사이에 첫 쪽이 새로 왔으면 이어 붙이지 않는다
      if (ref.read(creditProvider).value == first) {
        setState(() {
          _older = [..._older, ...credit.entries];
          _pages++;
        });
      }
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(creditProvider, (previous, next) {
      if (next.value != previous?.value) {
        setState(() {
          _older = const [];
          _pages = 1;
        });
      }
    });
    final async = ref.watch(creditProvider);
    final credit = currentOf(async);
    final Widget body;
    if (credit != null) {
      body = _content(context, credit);
    } else if (async.hasError && !async.isLoading) {
      body = MessageView.error(async.error!, onRetry: () => ref.invalidate(creditProvider));
    } else {
      body = const Padding(
        padding: EdgeInsets.all(AppSpace.s20),
        child: Column(
          spacing: AppSpace.s16,
          children: [Skeleton(height: 56), Skeleton(height: 56), Skeleton(height: 56)],
        ),
      );
    }
    final board = currentOf(ref.watch(missionsProvider));
    final claimable = board?.claimable ?? 0;
    final readyCount = board == null
        ? 0
        : [
            for (final mission in [...board.daily, ...board.once, ...board.events]) mission.state,
            for (final milestone in board.milestones) milestone.state,
          ].where((state) => state == MissionState.ready).length;
    return BackScaffold(
      title: '크레딧',
      body: Column(
        children: [
          Expanded(child: body),
          // 휴대폰의 행동 버튼은 화면 아래에 둔다
          if (credit != null && claimable > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s12),
              child: AppButton(
                label: '${commaText(claimable)} 크레딧 ${readyCount > 1 ? '한 번에 ' : ''}받기',
                onPressed: _claiming ? null : () => _claim(null),
              ),
            ),
        ],
      ),
    );
  }

  Widget _missions() {
    final async = ref.watch(missionsProvider);
    final board = currentOf(async);
    if (board != null) return MissionView(board: board, onClaim: _claiming ? null : _claim);
    if (async.hasError && !async.isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s28),
        child: SectionFailed(
          '미션을 불러오지 못했어요. ${errorMessageOf(async.error!)}',
          onRetry: () => ref.invalidate(missionsProvider),
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpace.s28),
      child: Skeleton(height: 112),
    );
  }

  Widget _content(BuildContext context, Credit credit) {
    final textTheme = Theme.of(context).textTheme;
    final entries = [...credit.entries, ..._older];
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s32),
      children: [
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('남은 크레딧', style: textTheme.bodyMedium),
              Row(
                spacing: AppSpace.s8,
                children: [
                  const LineIcon(_coinPath, size: AppSpace.s32),
                  // 받으면 숫자가 올라간다. "동작 줄이기"를 켜면 바로 바뀐다
                  TweenAnimationBuilder<int>(
                    tween: IntTween(end: credit.balance),
                    duration: AppMotion.of(context, AppMotion.move),
                    curve: AppMotion.standard,
                    builder: (_, value, _) => Text(commaText(value), style: textTheme.headlineMedium),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        if (credit.paid != 0) MutedText('받은 크레딧 ${commaText(credit.earned)} · 산 크레딧 ${commaText(credit.paid)}'),
        const MutedText('AI에게 질문하거나 족보를 살 때 써요. 족보를 올리거나 좋아요를 받아도 받을 수 있어요.'),
        _missions(),
        Semantics(header: true, child: Text('받고 쓴 내역', style: textTheme.titleLarge)),
        const SizedBox(height: AppSpace.s8),
        if (entries.isEmpty) const MutedText('크레딧을 받으면 여기에 내역이 쌓여요.'),
        for (final entry in entries) _entry(context, entry),
        if (_pages < credit.totalPages) AppLinkButton(label: '더 보기', onPressed: _busy ? null : _more),
      ],
    );
  }

  Widget _entry(BuildContext context, CreditEntry entry) {
    final textTheme = Theme.of(context).textTheme;
    final day = entry.createdAt.toUtc().add(const Duration(hours: 9));
    final reason = entry.reason;
    final detail = ['${day.month}월 ${day.day}일', if (reason != null && reason.isNotEmpty) reason].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: MergeSemantics(
        child: Row(
          spacing: AppSpace.s12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.label, style: textTheme.bodyLarge),
                  Text(keepWords(detail), style: textTheme.bodyMedium),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${entry.amount > 0 ? '+' : ''}${commaText(entry.amount)}',
                  style: textTheme.titleLarge?.copyWith(color: entry.amount > 0 ? context.colors.fgBrand : null),
                ),
                Text('남은 크레딧 ${commaText(entry.balance)}', style: textTheme.bodyMedium),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
