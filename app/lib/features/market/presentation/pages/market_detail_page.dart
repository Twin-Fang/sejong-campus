import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/domain/entities/moderation.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/content_menu.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/market_item.dart';
import '../../domain/repositories/market_repository.dart';
import '../../market_providers.dart';
import '../market_chat.dart';
import '../market_labels.dart';
import '../providers/market_data_providers.dart';
import '../widgets/applicant_list.dart';
import '../widgets/bottom_dock.dart';
import '../widgets/detail_body.dart';

/// 글 하나. 종류마다 내용이 다르고, 주 버튼은 아래에 붙어 있다.
class MarketDetailPage extends ConsumerWidget {
  const MarketDetailPage({super.key, required this.id});

  final String id;

  void _leave(BuildContext context, WidgetRef ref) {
    // 사라진 글의 상세는 다시 받지 않는다
    refreshMarket(ref);
    context.canPop() ? context.pop() : context.go('/market');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = currentOf(ref.watch(meProvider));
    // 이용에 동의하기 전에는 서버가 글을 주지 않는다
    final found = me != null && me.communityConsented ? ref.watch(marketDetailProvider(id)) : null;
    final detail = found == null ? null : currentOf(found);
    return BackScaffold(
      title: detail?.item.type.label ?? '장터',
      actions: [
        if (detail != null)
          ContentMenu(
            target: (kind: TargetKind.post, id: id),
            mine: detail.mine,
            anonymous: false,
            onEdit: () => context.push('/market/$id/edit'),
            onDelete: () => ref.read(marketRepositoryProvider).delete(id),
            onGone: () => _leave(context, ref),
          ),
      ],
      body: CommunityGate(
        failed: '장터를 불러오지 못했어요',
        builder: (_) => switch (found) {
          _ when detail != null => _Detail(detail: detail),
          AsyncValue(isLoading: false, error: AppException(statusCode: 400 || 404)) => MessageView(
            scene: SolidScene.lost,
            title: '글을 찾지 못했어요',
            message: '지웠거나 볼 수 없는 글이에요.',
            actionLabel: '장터로 가기',
            onAction: () => context.go('/market'),
          ),
          AsyncValue(isLoading: false, :final error?) => MessageView.error(
            error,
            onRetry: () => ref.invalidate(marketDetailProvider(id)),
          ),
          _ => const SkeletonDetail(top: Skeleton(width: 240, height: 240, radius: AppRadius.r4), facts: 4),
        },
      ),
    );
  }
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail({required this.detail});

  final MarketDetail detail;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  bool _busy = false;

  /// 바꾸는 중인 거래 상태. 서버가 받기 전에도 고른 칸이 옮겨 가게 한다.
  SaleStatus? _changing;

  /// 글쓴이가 고른 지원자. 고르기 전에는 이미 맡긴 학생이다.
  String? _pickedId;

  MarketDetail get _detail => widget.detail;
  MarketItem get _item => _detail.item;
  bool get _isErrand => _item.type == MarketType.errand;

  Future<void> _refresh() async {
    try {
      ref.invalidate(marketDetailProvider(_item.id));
      await ref.read(marketDetailProvider(_item.id).future);
    } catch (error) {
      // 보던 내용은 그대로 두고 실패만 알린다
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  /// 서버에 보내고 새 상태를 받을 때까지 버튼을 막는다. 실패해도 그사이 마감됐을 수 있어 다시 받는다.
  Future<void> _run(Future<void> Function(MarketRepository repository) request, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    final sent = await attempt(context, () => request(ref.read(marketRepositoryProvider)));
    if (!mounted) return;
    if (sent) {
      AppHaptics.success();
      showNotice(context, done);
    }
    refreshMarket(ref, _item.id);
    refreshMarketChats(ref);
    try {
      await ref.read(marketDetailProvider(_item.id).future);
    } catch (_) {
      // 바뀐 것은 이미 알렸다. 당겨서 다시 받을 수 있다
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _changing = null;
      });
    }
  }

  Future<void> _setStatus(SaleStatus status, String done) async {
    if (_busy || status == _item.status) return;
    _changing = status;
    await _run((repository) => repository.setStatus(_item.id, status), done);
  }

  Future<void> _join() =>
      _run((repository) => repository.join(_item.id), _isErrand ? '지원했어요. 글쓴이가 고르면 알 수 있어요.' : '참여했어요');

  Future<void> _openChat() async {
    if (_busy) return;
    setState(() => _busy = true);
    String? roomId;
    await attempt(context, () async => roomId = await ref.read(marketRepositoryProvider).openChat(_item.id));
    if (!mounted) return;
    setState(() => _busy = false);
    if (roomId != null) context.push('/chat/$roomId');
  }

  Future<void> _withdraw() async {
    final (title, message, label, done) = switch (_item) {
      MarketItem(selected: true) => ('맡은 일을 취소할까요?', '글쓴이가 다른 학생을 다시 찾아요.', '일 취소하기', '맡은 일을 취소했어요'),
      _ when _isErrand => ('지원을 취소할까요?', '마감 전에는 다시 지원할 수 있어요.', '지원 취소하기', '지원을 취소했어요'),
      _ => ('참여를 취소할까요?', '단체 채팅방에서도 나가요. 자리가 남아 있으면 마감 전에 다시 참여할 수 있어요.', '참여 취소하기', '참여를 취소했어요'),
    };
    final confirmed = await showConfirmDialog(context, title: title, message: message, confirmLabel: label);
    if (confirmed && mounted) await _run((repository) => repository.leave(_item.id), done);
  }

  @override
  Widget build(BuildContext context) {
    final picking = _detail.mine && _isErrand && _detail.participants.isNotEmpty;
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (picking) ..._picking() else DetailBody(detail: _detail),
                  if (_detail.mine && _item.type == MarketType.usedGoods) _statusChips(),
                ],
              ),
            ),
          ),
        ),
        ?_detail.mine ? _ownerDock() : _dock(),
      ],
    );
  }

  Widget _statusChips() => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        Text('거래 상태', style: Theme.of(context).textTheme.titleLarge),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final status in SaleStatus.values)
              AppChip(
                label: status.label,
                selected: (_changing ?? _item.status) == status,
                onTap: () => _setStatus(status, '거래 상태를 바꿨어요: ${status.label}'),
              ),
          ],
        ),
      ],
    ),
  );

  MarketParticipant? get _assigned => _detail.participants.where((one) => one.selected).firstOrNull;

  MarketParticipant? get _picked => _detail.participants.where((one) => one.id == _pickedId).firstOrNull ?? _assigned;

  /// 지원한 학생이 있는 내 심부름. 글 내용보다 고르는 일이 먼저다.
  List<Widget> _picking() {
    final textTheme = Theme.of(context).textTheme;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s4,
          children: [
            DetailHeading(item: _item),
            Text(keepWords('사례금 ${_item.priceText} · ${whenText(_item.deadline!)}까지'), style: textTheme.bodyMedium),
          ],
        ),
      ),
      const SectionGap(),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              keepWords(_assigned == null ? '누구에게 맡길까요?' : '${_callName(_assigned!)} 님에게 맡겼어요'),
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpace.s4),
            Text('${_detail.participants.length}명이 해보겠다고 했어요.', style: textTheme.bodyMedium),
            const SizedBox(height: AppSpace.s8),
            ApplicantList(
              applicants: _detail.participants,
              pickedId: _picked?.id,
              onPick: _item.isSold || _busy ? null : (id) => setState(() => _pickedId = id),
            ),
          ],
        ),
      ),
      if (!_item.isSold)
        DetailTip(
          _assigned == null ? assignTip(_detail.participants.length - 1) : '사례금은 일을 마친 뒤 직접 줘요. 다른 학생을 골라 바꿔 맡길 수 있어요.',
        ),
    ];
  }

  /// "25학번 이야기학과 서**"의 "서**".
  String _callName(MarketParticipant one) => one.name.split(' ').last;

  /// 글쓴이의 버튼. 중고거래는 본문의 거래 상태로 바꾸고, 산 사람마다 다른 방은 채팅 탭에서 본다.
  Widget? _ownerDock() {
    final picked = _picked;
    if (_item.type == MarketType.usedGoods) return null;
    if (_item.isSold) {
      final reopens = !_item.isPast && _assigned == null;
      return _dockOf(
        chat: true,
        action: reopens ? (_isErrand ? '다시 찾기' : '다시 모집하기', () => _setStatus(SaleStatus.onSale, '다시 받고 있어요')) : null,
      );
    }
    if (picked != null && !picked.selected) {
      final name = _callName(picked);
      return _dockOf(
        action: ('$name 님에게 맡기기', () => _run((repository) => repository.select(_item.id, picked.id), '$name 님에게 맡겼어요')),
      );
    }
    if (_assigned != null) {
      return _dockOf(chat: true, action: ('거래 마치기', () => _setStatus(SaleStatus.sold, '거래를 마쳤어요')));
    }
    if (_isErrand && _detail.participants.isNotEmpty) return _dockOf(action: ('맡길 학생을 골라 주세요', null));
    // 모두 모였거나 시간이 지난 공동구매는 물건을 나눈 뒤에 마친다
    if (_item.type == MarketType.groupBuy && _item.closed) {
      return _dockOf(chat: true, action: ('거래 마치기', () => _setStatus(SaleStatus.sold, '거래를 마쳤어요')));
    }
    return _dockOf(
      chat: true,
      action: _item.isPast
          ? null
          : _isErrand
          ? ('그만 찾기', () => _setStatus(SaleStatus.sold, '그만 찾기로 했어요'))
          : ('모집 마치기', () => _setStatus(SaleStatus.sold, '모집을 마쳤어요')),
      isQuiet: true,
    );
  }

  /// 다른 학생의 버튼.
  Widget? _dock() {
    if (_item.type == MarketType.usedGoods) {
      return _item.isSold
          ? _dockOf(action: ('거래가 끝났어요', null))
          : _dockOf(action: ('채팅하기', _openChat), note: '돈은 만나서 물건을 확인한 뒤 직접 주고받아요.');
    }
    if (_item.canLeave) {
      return _dockOf(
        chat: true,
        action: (_item.selected ? '맡은 일 취소하기' : (_isErrand ? '지원 취소하기' : '참여 취소하기'), _withdraw),
        isQuiet: true,
        note: switch (_item.type) {
          MarketType.errand => _item.selected ? '사례금은 일을 마친 뒤 직접 받아요.' : '글쓴이가 고르고 있어요.',
          MarketType.meal => '${whenText(_item.deadline!)}에 만나요.',
          _ => '돈은 물건을 나눌 때 글쓴이에게 직접 줘요.',
        },
      );
    }
    if (_item.closed) {
      return hasMarketChat(_detail)
          ? _dockOf(chat: true, note: '${_item.stateText}.')
          : _dockOf(action: (_item.stateText, null));
    }
    return switch (_item.type) {
      MarketType.errand => _dockOf(action: ('해볼게요', _join)),
      MarketType.meal => _dockOf(action: ('참여하기', _join), note: '참여하면 단체 채팅방에 들어가요.'),
      _ => _dockOf(action: ('참여하기', _join), note: '돈은 물건을 나눌 때 글쓴이에게 직접 줘요.'),
    };
  }

  /// 아래의 버튼. [chat]이면 대화할 방이 있을 때 "채팅방 가기"가 붙고, 곁의 버튼([isQuiet])이 있으면 그것이 주 버튼이 된다.
  Widget? _dockOf({(String, VoidCallback?)? action, bool chat = false, bool isQuiet = false, String? note}) {
    final hasChat = chat && hasMarketChat(_detail);
    final buttons = [
      if (action case (final label, final onPressed))
        AppButton(label: label, neutral: isQuiet, onPressed: _busy ? null : onPressed),
      if (hasChat) AppButton(label: '채팅방 가기', neutral: action != null && !isQuiet, onPressed: _busy ? null : _openChat),
    ];
    if (buttons.isEmpty) return null;
    // 큰 글자에서는 버튼 이름이 끊기지 않게 위아래로 놓는다
    final isLarge = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return BottomDock(
      note: note,
      child: isLarge
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: buttons)
          : Row(
              spacing: AppSpace.s8,
              children: [for (final button in buttons) Expanded(child: button)],
            ),
    );
  }
}
