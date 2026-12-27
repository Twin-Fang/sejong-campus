import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../event/presentation/event_labels.dart';
import '../../../me/domain/entities/mission.dart';
import '../../../me/me_providers.dart';
import '../../../me/presentation/claim_mission.dart';
import '../../../me/presentation/providers/me_data_providers.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../meet/presentation/meet_labels.dart' show askLeave;
import '../../domain/entities/promotion.dart';
import '../../domain/repositories/promotion_repository.dart';
import '../../promotion_providers.dart';
import '../promotion_labels.dart';
import '../providers/promotion_provider.dart';
import '../widgets/first_come_panel.dart';
import '../widgets/gifticon_card.dart';
import '../widgets/promotion_about.dart';
import '../widgets/promotion_art.dart';
import '../widgets/promotion_result.dart';
import '../widgets/promotion_steps.dart';
import '../widgets/receiver_form.dart';

const _alarmBefore = Duration(minutes: 10);

/// 선착순의 결과가 나온 뒤 이만큼은 누른 것을 버린다.
const _settle = Duration(milliseconds: 1500);
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 이벤트 하나: 응모하고, 선착순으로 받고, 크레딧을 받고, 결과와 경품을 본다. 알림과 배너를 누르면 여는 화면이다.
class PromotionPage extends ConsumerStatefulWidget {
  const PromotionPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<PromotionPage> createState() => _PromotionPageState();
}

class _PromotionPageState extends ConsumerState<PromotionPage> {
  late final _provider = promotionProvider(widget.id);
  final _code = TextEditingController();
  bool _busy = false;

  /// 알려 준 받을 곳을 다시 적는 중이다.
  bool _isEditing = false;

  /// 받을 곳을 적다가 말았다. 나가기 전에 묻는다.
  bool _isTyping = false;

  /// 연달아 누르던 자리에 새로 생긴 버튼이 눌리지 않게 막고 있다.
  bool _isSettling = false;

  PromotionRepository get _repository => ref.read(promotionRepositoryProvider);

  Future<void> _refresh() => ref.read(_provider.notifier).refresh();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  /// 바꾸는 요청을 보내고 이벤트를 다시 읽는다. 바꿨으면 true다.
  Future<bool> _change(Future<void> Function() action, {String? doneMessage, NoticeKind kind = NoticeKind.done}) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final done = await attempt(context, action);
    if (!mounted) return done;
    await _refresh();
    if (!mounted) return done;
    setState(() => _busy = false);
    if (done && doneMessage != null) showNotice(context, doneMessage, kind: kind);
    return done;
  }

  Future<void> _press() async {
    final isWon = await ref.read(_provider.notifier).press();
    isWon ? AppHaptics.success() : AppHaptics.error();
    // 받지 못한 까닭이 나왔으면 버튼이 그대로라 바로 다시 누를 수 있다
    if (!mounted || ref.read(_provider).problem != null) return;
    setState(() => _isSettling = true);
    await Future<void>.delayed(_settle);
    if (mounted) setState(() => _isSettling = false);
  }

  Future<void> _cancel() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '응모를 취소할까요?',
      message: '추첨에서 빠져요. 끝나기 전에는 다시 응모할 수 있어요.',
      confirmLabel: '응모 취소하기',
    );
    if (!confirmed || !mounted) return;
    await _change(() => _repository.cancelEntry(widget.id), doneMessage: '응모를 취소했어요', kind: NoticeKind.undone);
  }

  Future<void> _saveReceiver(PrizeReceiver receiver) async {
    final done = await _change(() => _repository.saveReceiver(widget.id, receiver), doneMessage: '받을 곳을 알려 줬어요');
    if (!done || !mounted) return;
    setState(() {
      _isEditing = false;
      _isTyping = false;
    });
  }

  Future<void> _leave() async {
    final leaves = await askLeave(context, title: '저장하지 않고 나갈까요?', message: '적은 받을 곳이 사라져요.');
    if (leaves && mounted) context.canPop() ? context.pop() : context.go('/');
  }

  Future<void> _claimCredit() async {
    if (_busy) return;
    setState(() => _busy = true);
    await claimMission(context, ref, widget.id);
    if (!mounted) return;
    await _refresh();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _sendCode() async {
    final code = _code.text.trim();
    if (code.isEmpty) return;
    FocusScope.of(context).unfocus();
    final done = await _change(() => ref.read(meRepositoryProvider).enterMissionCode(widget.id, code));
    if (done) ref.invalidate(missionsProvider);
  }

  Future<void> _openCreditLink(String url) async {
    if (_busy) return;
    setState(() => _busy = true);
    // 우리 앱의 화면을 여는 링크면 이 화면이 닫힐 수 있어, 닫혀도 참여를 남기게 먼저 꺼내 둔다
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      if (await openLink(context, url)) {
        await container.read(meRepositoryProvider).openMissionLink(widget.id);
        container.invalidate(missionsProvider);
      }
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (!mounted) return;
    await _refresh();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(_provider), promotion = view.promotion, now = view.now;
    if (promotion == null) {
      return BackScaffold(
        title: '이벤트',
        body: view.failure == null
            ? const SkeletonDetail(facts: 4)
            : isPromotionGone(view.failure)
            ? MessageView(
                scene: SolidScene.lost,
                title: '이벤트를 찾지 못했어요',
                message: '주소를 다시 확인하거나 다른 이벤트를 찾아보세요.',
                actionLabel: '이벤트 보기',
                onAction: _openList,
              )
            : MessageView.error(view.failure!, title: '이벤트를 불러오지 못했어요', onRetry: ref.read(_provider.notifier).retry),
      );
    }
    final kind = promotion.summary.kind;
    final isWon = promotion.summary.mine?.state == PromotionOutcome.won;
    final (body, dock) = isWon || (promotion.result != null && kind != PromotionKind.firstCome)
        ? (_result(promotion, now), _resultDock(promotion))
        : switch (kind) {
            PromotionKind.firstCome => (_firstCome(promotion, view), _firstComeDock(promotion, view)),
            PromotionKind.credit => (_credit(promotion, now), _creditDock(promotion, now)),
            PromotionKind.raffle => (_raffle(promotion, now), _raffleDock(promotion, now)),
          };
    return RefetchOnReturn(
      path: '/promotions/${widget.id}',
      onReturn: ref.read(_provider.notifier).revisit,
      child: BackScaffold(
        title: '이벤트',
        onBack: _isTyping ? _leave : null,
        body: AbsorbPointer(
          absorbing: _isSettling,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                // 적던 글이 화면 밖으로 밀려도 남게 한 번에 그린다
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: AppSpace.s12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
                ),
              ),
              if (dock.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: dock),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 열린 이벤트의 목록으로 간다. 목록에서 왔으면 또 쌓지 않고 돌아가서 "진행 중"을 보이게 한다.
  void _openList() {
    final matches = GoRouter.of(context).routerDelegate.currentConfiguration.matches;
    final isFromList = matches.length > 1 && matches[matches.length - 2].matchedLocation == '/promotions';
    isFromList ? context.pop(true) : context.pushReplacement('/promotions');
  }

  Widget _head(PromotionSummary summary, [({String text, bool isHot})? when]) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PromotionArt(summary),
          const SizedBox(height: AppSpace.s20),
          if (when != null)
            Text(
              keepWords(when.text),
              style: textTheme.bodyMedium?.copyWith(
                color: when.isHot ? context.colors.fgBrand : null,
                fontWeight: AppFont.bold,
              ),
            ),
          Semantics(header: true, child: Text(keepWords(summary.title), style: textTheme.headlineMedium)),
          if (when != null) ..._description(summary),
        ],
      ),
    );
  }

  List<Widget> _description(PromotionSummary summary) => [
    if (summary.description.isNotEmpty) ...[
      const SizedBox(height: AppSpace.s8),
      Text(
        keepWords(summary.description),
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(color: context.colors.fgMuted, fontWeight: AppFont.regular),
      ),
    ],
  ];

  /// 경품, 알아 둘 것, 공식 규칙.
  List<Widget> _about(Promotion promotion, DateTime now, {Widget? steps}) => [
    if (promotion.summary.prizes.isNotEmpty) ...[PromotionPrizes(promotion.summary.prizes), const SectionGap()],
    if (steps != null) ...[
      PromotionSection(title: '참여 방법', children: [steps]),
      const SectionGap(),
    ],
    PromotionTerms(promotion, now: now),
    const PromotionRuleNote(),
  ];

  Widget _note(String text) => Semantics(
    liveRegion: true,
    child: Text(keepWords(text), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
  );

  /// 여는 알림. 열리기 10분 전부터는 기다리면 되므로 보이지 않는다.
  List<Widget> _alarm(PromotionSummary summary, DateTime now, {bool isMain = false}) {
    final hasAlarm = summary.hasAlarm;
    return [
      if (summary.startsAt.difference(now) > _alarmBefore)
        AppButton(
          label: hasAlarm ? '여는 알림을 받고 있어요' : '여는 알림 받기',
          neutral: !isMain || hasAlarm,
          onPressed: _busy
              ? null
              : () => _change(
                  () => _repository.setAlarm(widget.id, !hasAlarm),
                  doneMessage: hasAlarm ? '여는 알림을 껐어요' : '열리기 10분 전에 알려 드릴게요',
                  kind: hasAlarm ? NoticeKind.undone : NoticeKind.done,
                ),
        ),
    ];
  }

  List<Widget> _raffle(Promotion promotion, DateTime now) => [
    _head(promotion.summary, whenOf(promotion.summary, now)),
    const SectionGap(),
    ..._about(promotion, now, steps: RaffleSteps(promotion, now: now)),
  ];

  List<Widget> _raffleDock(Promotion promotion, DateTime now) {
    final summary = promotion.summary, stage = summary.stageAt(now);
    final appliedAt = summary.mine?.appliedAt, announceAt = atText(summary.announceAt!, now);
    if (summary.isStopped) {
      return [_note('지금은 멈춘 이벤트예요. ${appliedAt == null ? '다른 이벤트를 찾아보세요.' : '응모한 것은 그대로 남아 있어요.'}')];
    }
    return switch (stage) {
      PromotionStage.soon => [_note('${atText(summary.startsAt, now)}에 열려요.'), ..._alarm(summary, now, isMain: true)],
      PromotionStage.ended => [
        _note('응모가 끝났어요. ${appliedAt == null ? '$announceAt에 결과를 볼 수 있어요.' : '결과가 나오면 알려 드릴게요.'}'),
      ],
      PromotionStage.now when appliedAt != null => [
        _note('$announceAt에 결과를 알려 드려요.'),
        AppButton(label: '응모 취소하기', neutral: true, onPressed: _busy ? null : _cancel),
      ],
      PromotionStage.now => [
        AppButton(
          label: promotion.isConditionMet ? '응모하기' : '조건을 채우면 응모할 수 있어요',
          onPressed: _busy || !promotion.isConditionMet
              ? null
              : () => _change(() => _repository.apply(widget.id), doneMessage: '응모했어요'),
        ),
      ],
    };
  }

  List<Widget> _firstCome(Promotion promotion, PromotionView view) {
    final now = view.now;
    return [
      _head(promotion.summary),
      Padding(
        padding: _side.copyWith(bottom: AppSpace.s24),
        child: FirstComePanel(promotion, now: now, isPressing: view.isPressing),
      ),
      const SectionGap(),
      if (promotion.result != null) PromotionWinners(promotion, now: now),
      ..._about(
        promotion,
        now,
        steps: promotion.condition == PromotionCondition.none
            ? null
            : ConditionStep(promotion, now: now, isOpen: promotion.summary.stageAt(now) != PromotionStage.ended),
      ),
      if (promotion.summary.description.isNotEmpty)
        Padding(
          padding: _side,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _description(promotion.summary)),
        ),
    ];
  }

  /// 받기 버튼. 여는 때가 되면 스스로 열린다.
  List<Widget> _firstComeDock(Promotion promotion, PromotionView view) {
    final summary = promotion.summary, now = view.now, stage = summary.stageAt(now), isMet = promotion.isConditionMet;
    if (stage == PromotionStage.ended) return [AppButton(label: '다른 이벤트 보기', neutral: true, onPressed: _openList)];
    return [
      if (view.problem case final problem? when !view.isPressing)
        Semantics(
          liveRegion: true,
          child: Text(
            keepWords(problem),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.colors.fgCritical, fontWeight: AppFont.semibold),
          ),
        ),
      AppButton(
        label: view.isPressing
            ? '받고 있어요'
            : !isMet
            ? '조건을 채우면 받을 수 있어요'
            : stage == PromotionStage.soon
            ? '${shortAt(summary.startsAt, now)}에 열려요'
            : '경품 받기',
        onPressed: stage == PromotionStage.now && isMet && !view.isPressing ? _press : null,
      ),
      ..._alarm(summary, now),
    ];
  }

  List<Widget> _credit(Promotion promotion, DateTime now) {
    final summary = promotion.summary, credit = summary.credit!;
    final canEnter =
        summary.stageAt(now) == PromotionStage.now && credit.state == MissionState.todo && credit.method == 'CODE';
    return [
      _head(summary, whenOf(summary, now)),
      const SectionGap(),
      ..._about(
        promotion,
        now,
        steps: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CreditSteps(credit),
            if (canEnter) ...[
              const SizedBox(height: AppSpace.s12),
              AppTextField(
                label: '현장에서 받은 코드',
                controller: _code,
                maxLength: 20,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _sendCode(),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  List<Widget> _creditDock(Promotion promotion, DateTime now) {
    final summary = promotion.summary, credit = summary.credit!;
    if (credit.state == MissionState.claimed) {
      return [AppButton(label: '크레딧 보러 가기', onPressed: () => context.push('/credit'))];
    }
    return switch (summary.stageAt(now)) {
      PromotionStage.soon => [_note('${atText(summary.startsAt, now)}에 열려요.'), ..._alarm(summary, now, isMain: true)],
      PromotionStage.ended => [_note('${summary.isSoldOut ? '준비한 크레딧이 모두 나갔어요.' : '끝난 이벤트예요.'} 다른 이벤트를 찾아보세요.')],
      PromotionStage.now when credit.state == MissionState.ready => [
        AppButton(label: '${creditText(credit.amount)} 받기', onPressed: _busy ? null : _claimCredit),
      ],
      PromotionStage.now when credit.method == 'LINK' => [
        AppButton(label: '링크 열기', onPressed: _busy ? null : () => _openCreditLink(credit.url ?? '')),
      ],
      PromotionStage.now => [
        ListenableBuilder(
          listenable: _code,
          builder: (_, _) =>
              AppButton(label: '코드 넣기', onPressed: _busy || _code.text.trim().isEmpty ? null : _sendCode),
        ),
      ],
    };
  }

  List<Widget> _result(Promotion promotion, DateTime now) {
    final summary = promotion.summary;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
        child: MyPromotionResult(summary, now: now),
      ),
      if (summary.mine?.state == PromotionOutcome.won) ?_prize(summary, now),
      const SectionGap(),
      if (promotion.result == null)
        ..._about(promotion, now)
      else ...[
        PromotionWinners(promotion, now: now),
        const SizedBox(height: AppSpace.s16),
        const PromotionRuleNote(),
      ],
    ];
  }

  /// 당첨한 경품. 기프티콘은 바로 보이고, 실물은 받을 곳을 적는다.
  Widget? _prize(PromotionSummary summary, DateTime now) {
    final mine = summary.mine!, sentAt = mine.sentAt, isClaimed = mine.claimedAt != null;
    final Widget prize;
    if (mine.delivery == PrizeDelivery.gifticon) {
      if (!isClaimed) return null;
      prize = GifticonCard(widget.id);
    } else if (sentAt != null) {
      prize = _note('${atText(sentAt, now)}에 보냈어요. 적어 준 연락처와 주소는 지웠어요.');
    } else if (isClaimed && !_isEditing) {
      prize = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s12,
        children: [
          _note('받을 곳을 알려 줬어요. 보내면 알려 드려요.'),
          if (mine.claimBy?.isAfter(now) ?? false)
            AppButton(label: '받을 곳 다시 적기', neutral: true, onPressed: () => setState(() => _isEditing = true)),
        ],
      );
    } else {
      prize = ReceiverForm(
        onTyping: (isTyping) {
          if (isTyping != _isTyping) setState(() => _isTyping = isTyping);
        },
        onSave: _saveReceiver,
      );
    }
    return Padding(
      padding: _side.copyWith(bottom: AppSpace.s24),
      child: prize,
    );
  }

  List<Widget> _resultDock(Promotion promotion) {
    final mine = promotion.summary.mine;
    if (mine?.state != PromotionOutcome.won) return [AppButton(label: '열려 있는 이벤트 보기', onPressed: _openList)];
    return [
      if (mine!.delivery == PrizeDelivery.gifticon && mine.claimedAt == null)
        AppButton(
          label: '기프티콘 받기',
          onPressed: _busy ? null : () => _change(() => _repository.claimGifticon(widget.id)),
        ),
    ];
  }
}
