import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/domain/entities/moderation.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/content_menu.dart';
import '../../../market/presentation/widgets/bottom_dock.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/gathering.dart';
import '../../domain/repositories/gather_repository.dart';
import '../../gather_providers.dart';
import '../gather_labels.dart';
import '../providers/gather_data_providers.dart';
import '../widgets/gathering_body.dart';

/// 글 하나. 참여하고, 지원하고, 글쓴이는 고르고 마친다. 주 버튼은 아래에 붙어 있다.
class GatheringPage extends ConsumerWidget {
  const GatheringPage({super.key, required this.id});

  final String id;

  void _leave(BuildContext context, WidgetRef ref) {
    // 사라진 글의 상세는 다시 받지 않는다
    refreshGather(ref);
    context.canPop() ? context.pop() : context.go(gatherPath);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = currentOf(ref.watch(meProvider));
    final provider = gatherDetailProvider(id);
    // 이용에 동의하기 전에는 서버가 글을 주지 않는다
    final found = me != null && me.communityConsented ? ref.watch(provider) : null;
    final detail = found == null ? null : currentOf(found);
    return RefetchOnReturn(
      path: '$gatherPath/$id',
      // 채팅방에서 나가면 참여도 취소된다
      onReturn: () => ref.invalidate(provider),
      child: BackScaffold(
        title: detail?.item.type.label ?? '같이 하기',
        actions: [
          if (detail != null)
            ContentMenu(
              target: (kind: TargetKind.post, id: id),
              mine: detail.item.isMine,
              anonymous: false,
              onEdit: detail.item.hasMet ? null : () => context.push('$gatherPath/$id/edit'),
              onDelete: () => ref.read(gatherRepositoryProvider).delete(id),
              deleteMessage: '참여한 기록도 함께 지워요. 채팅방은 남아요. 되돌릴 수 없어요.',
              onGone: () => _leave(context, ref),
            ),
        ],
        body: CommunityGate(
          failed: '같이 하기를 불러오지 못했어요',
          builder: (_) => switch (found) {
            _ when detail != null => _Detail(detail: detail),
            AsyncValue(isLoading: false, error: AppException(statusCode: 400 || 404)) => GatheringGone(
              onClose: () => context.canPop() ? context.pop() : context.go(gatherPath),
            ),
            AsyncValue(isLoading: false, :final error?) => MessageView.error(
              error,
              title: '글을 불러오지 못했어요',
              onRetry: () => ref.invalidate(provider),
            ),
            _ => const SkeletonDetail(facts: 3),
          },
        ),
      ),
    );
  }
}

/// 지웠거나, 숨겼거나, 볼 수 없는 글.
class GatheringGone extends StatelessWidget {
  const GatheringGone({super.key, required this.onClose, this.title = '글을 찾지 못했어요'});

  final VoidCallback onClose;
  final String title;

  @override
  Widget build(BuildContext context) => MessageView(
    scene: SolidScene.lost,
    title: title,
    message: '지웠거나 볼 수 없는 글이에요.',
    actionLabel: '뒤로 가기',
    onAction: onClose,
  );
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail({required this.detail});

  final GatherDetail detail;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  bool _busy = false;

  Gathering get _item => widget.detail.item;

  Future<void> _refresh() async {
    try {
      ref.invalidate(gatherDetailProvider(_item.id));
      await ref.read(gatherDetailProvider(_item.id).future);
    } catch (error) {
      // 보던 내용은 그대로 두고 실패만 알린다
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  /// 서버에 보내고 새 상태를 받을 때까지 버튼을 막는다. 실패해도 그사이 자리가 찼을 수 있어 다시 받는다.
  Future<void> _run(Future<void> Function(GatherRepository repository) request, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    final sent = await attempt(context, () => request(ref.read(gatherRepositoryProvider)));
    if (!mounted) return;
    if (sent) {
      AppHaptics.success();
      showNotice(context, done);
    }
    refreshGather(ref, _item.id);
    try {
      await ref.read(gatherDetailProvider(_item.id).future);
    } catch (_) {
      // 바뀐 것은 이미 알렸다. 당겨서 다시 받을 수 있다
    }
    if (mounted) setState(() => _busy = false);
  }

  void _join() => _item.isApproval || _item.roles.isNotEmpty
      ? context.push('$gatherPath/${_item.id}/apply')
      : _run((repository) => repository.join(_item.id), '함께하게 됐어요');

  Future<void> _openRoom(String Function(String roomId) pathOf) async {
    if (_busy) return;
    setState(() => _busy = true);
    String? roomId;
    await attempt(context, () async => roomId = await ref.read(gatherRepositoryProvider).openChat(_item.id));
    if (!mounted) return;
    setState(() => _busy = false);
    if (roomId case final roomId?) context.push(pathOf(roomId));
  }

  void _openChat() => _openRoom((roomId) => '/chat/$roomId');

  Future<void> _withdraw() async {
    final isApplied = _item.isApplied;
    final confirmed = await showConfirmDialog(
      context,
      title: isApplied ? '지원을 취소할까요?' : '참여를 취소할까요?',
      message: isApplied ? '모집하는 동안에는 다시 지원할 수 있어요.' : '단체 채팅방에서도 나가고 지난 대화는 다시 볼 수 없어요. 자리가 있으면 다시 참여할 수 있어요.',
      confirmLabel: isApplied ? '지원 취소하기' : '참여 취소하기',
    );
    if (confirmed && mounted) {
      await _run((repository) => repository.leave(_item.id), isApplied ? '지원을 취소했어요' : '참여를 취소했어요');
    }
  }

  Future<void> _remove(GatherMember member) async {
    final after = _item.isFinished || _item.isOver
        ? '모집이 끝나서 새로 모으려면 새 글을 올려야 해요.'
        : '자리가 다시 열리고, 이 학생은 내가 풀어 줄 때까지 이 글에 다시 ${_item.joinWord}할 수 없어요.';
    final confirmed = await showConfirmDialog(
      context,
      title: '${seatName(member.name)} 님을 내보낼까요?',
      message: '단체 채팅방에서도 나가고, 내보낸 학생에게 알려요. $after',
      confirmLabel: '내보내기',
    );
    if (confirmed && mounted) await _run((repository) => repository.removeMember(_item.id, member.id), '내보냈어요');
  }

  Future<void> _restore(GatherRemoved member) async {
    final word = _item.joinWord;
    final confirmed = await showConfirmDialog(
      context,
      title: '${seatName(member.name)} 님이 다시 $word할 수 있게 할까요?',
      message: '바로 함께하게 되지는 않아요. 이 학생에게 알리고, 자리가 있으면 직접 다시 $word할 수 있어요.',
      confirmLabel: '풀어 주기',
    );
    if (confirmed && mounted) {
      await _run((repository) => repository.restoreMember(_item.id, member.id), '이제 다시 $word할 수 있어요');
    }
  }

  Future<void> _close() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '모집을 마칠까요?',
      message: '다시 모으려면 새 글을 올려야 해요. 함께하는 학생과 채팅방은 그대로 있어요.',
      confirmLabel: '모집 마치기',
    );
    if (confirmed && mounted) await _run((repository) => repository.close(_item.id), '모집을 마쳤어요');
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s24),
            child: GatheringBody(
              detail: widget.detail,
              busy: _busy,
              onMeet: () => _openRoom((roomId) => '/meets/new?room=$roomId'),
              onRemove: _remove,
              onRestore: _restore,
            ),
          ),
        ),
      ),
      ?_dock(),
    ],
  );

  /// 아래의 주 버튼과 곁의 버튼, 그 위의 안내.
  Widget? _dock() {
    final item = _item;
    AppButton main(String label, VoidCallback onPressed, {bool neutral = false}) =>
        AppButton(label: label, neutral: neutral, onPressed: _busy ? null : onPressed);
    AppLinkButton link(String label, VoidCallback onPressed) =>
        AppLinkButton(label: label, onPressed: _busy ? null : onPressed);

    if (item.isMine) {
      final isTogether = item.participantCount > 1, isOpen = !item.isFinished && !item.hasMet && !item.isFull;
      // 모집 마감이 지나도 글쓴이가 마치기 전에는 고를 수 있다
      final canPick = item.isApproval && isOpen && item.applicantCount > 0;
      return _dockOf(
        note: canPick || isTogether || !isOpen
            ? null
            : item.isApproval
            ? '지원한 학생이 생기면 알려 드려요.'
            : '함께할 학생이 들어오면 알려 드려요.',
        buttons: [
          if (canPick) main('지원한 학생 ${item.applicantCount}명 보기', () => context.push('$gatherPath/${item.id}/pick')),
          if (isTogether) main('채팅방 가기', _openChat, neutral: canPick),
          if (isOpen) link('모집 마치기', _close),
        ],
      );
    }
    if (item.isJoined) {
      return _dockOf(buttons: [main('채팅방 가기', _openChat), if (!item.hasMet) link('참여 취소하기', _withdraw)]);
    }
    if (item.isApplied) {
      return _dockOf(
        note: item.isFinished || item.isFull ? '글쓴이가 다른 학생과 함께하기로 했어요.' : '글쓴이가 고르면 알려 드려요.',
        buttons: [main('지원 취소하기', _withdraw, neutral: true)],
      );
    }
    if (item.isRemoved || item.isClosed) {
      return _dockOf(
        note: item.isRemoved ? '글쓴이가 내보내서 이 글에는 다시 ${item.joinWord}할 수 없어요.' : '${item.state.label}. 지금은 다른 글을 둘러보세요.',
        buttons: [main('다른 글 보기', () => context.push('$gatherPath?type=${item.type.code}'), neutral: true)],
      );
    }
    if (item.isApproval) return _dockOf(note: '글쓴이가 고르면 단체 채팅방에 들어가요.', buttons: [main('지원하기', _join)]);
    return _dockOf(note: '참여하면 단체 채팅방에 들어가요.', buttons: [main(item.type == GatherType.taxi ? '같이 타기' : '참여하기', _join)]);
  }

  Widget? _dockOf({required List<Widget> buttons, String? note}) => buttons.isEmpty
      ? null
      : BottomDock(
          note: note,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: buttons),
        );
}
