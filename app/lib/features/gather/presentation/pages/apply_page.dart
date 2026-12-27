import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../community/domain/entities/post.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../market/presentation/market_labels.dart' show seatsLeftText;
import '../../../market/presentation/widgets/bottom_dock.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../meet/presentation/meet_labels.dart' show askLeave;
import '../../domain/entities/gathering.dart';
import '../../gather_providers.dart';
import '../gather_labels.dart';
import '../providers/gather_data_providers.dart';
import '../widgets/gather_fields.dart' show OptionCards, nextPath;
import '../widgets/gather_loader.dart';

const _maxMessage = 300;

/// 지원하기. 역할이 있으면 고르고, 지원받는 글이면 한마디를 적는다. 역할만 있는 바로 참여 글도 여기에서 고른다.
class ApplyPage extends StatelessWidget {
  const ApplyPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => GatherLoader(
    id: id,
    title: '지원하기',
    builder: (me, detail) => _Apply(me: me, item: detail.item),
  );
}

typedef _Draft = ({String? roleId, String message});

class _Apply extends ConsumerStatefulWidget {
  const _Apply({required this.me, required this.item});

  final Me me;
  final Gathering item;

  @override
  ConsumerState<_Apply> createState() => _ApplyState();
}

class _ApplyState extends ConsumerState<_Apply> with KeepsDraft<_Apply, _Draft> {
  final _message = TextEditingController();
  late String? _roleId = _openRoles.length == 1 ? _openRoles.single.id : null;
  bool _busy = false;

  Gathering get _item => widget.item;
  Iterable<GatherRole> get _openRoles => _item.roles.where((role) => role.count < role.capacity);

  @override
  String get draftName => 'gather-apply ${_item.id}';

  @override
  _Draft get draft => (roleId: _roleId, message: _message.text);

  @override
  set draft(_Draft kept) {
    _roleId = kept.roleId;
    _message.text = kept.message;
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  void _close() => context.canPop() ? context.pop() : context.go('$gatherPath/${_item.id}');

  Future<void> _leave() async {
    if (_busy) return;
    if (await askLeave(context, title: '지원하지 않고 나갈까요?', message: '적은 한마디가 사라져요.') && mounted) _close();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final sent = await attempt(
      context,
      () => ref
          .read(gatherRepositoryProvider)
          .join(_item.id, roleId: _roleId, message: _item.isApproval ? _message.text.trim() : null),
    );
    if (!mounted) return;
    refreshGather(ref, _item.id);
    if (sent) {
      AppHaptics.success();
      showNotice(context, _item.isApproval ? '지원했어요. 글쓴이가 고르면 알려 드려요.' : '함께하게 됐어요');
      _close();
      return;
    }
    setState(() => _busy = false);
    // 그사이 모집이 끝났거나 글쓴이가 나를 내보냈으면 적던 것을 보낼 곳이 없다
    final now = await ref.read(gatherDetailProvider(_item.id).future).then((it) => it.item, onError: (_) => _item);
    if (mounted && (now.isClosed || now.isRemoved)) _close();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _message,
    builder: (context, _) {
      final textTheme = Theme.of(context).textTheme;
      final role = _openRoles.where((role) => role.id == _roleId).firstOrNull;
      final hasMessage = _message.text.trim().isNotEmpty;
      final verb = _item.isApproval ? '지원하기' : '참여하기';
      final isReady = (_item.roles.isEmpty || role != null) && (!_item.isApproval || hasMessage);
      return BackScaffold(
        title: verb,
        onBack: hasMessage || _busy ? _leave : null,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpace.s20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpace.s20,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              keepWords(_item.roles.isEmpty ? '글쓴이에게 나를 알려 주세요' : '어떤 역할을 해볼래요?'),
                              style: textTheme.headlineMedium,
                            ),
                          ),
                          if (_item.roles.isNotEmpty)
                            OptionCards([
                              for (final role in _item.roles)
                                (
                                  title: role.name,
                                  hint: seatsLeftText(role.capacity - role.count),
                                  isSelected: role.id == _roleId,
                                  onTap: role.count >= role.capacity ? null : () => setState(() => _roleId = role.id),
                                ),
                            ]),
                          if (_item.isApproval)
                            AppTextField(
                              label: '글쓴이에게 한마디',
                              hint: '해본 것이나 함께할 수 있는 때를 적어 주세요',
                              controller: _message,
                              minLines: 4,
                              maxLines: 8,
                              maxLength: _maxMessage,
                            ),
                        ],
                      ),
                    ),
                    if (_item.isApproval) ...[const SectionGap(), _MyProfile(widget.me)],
                  ],
                ),
              ),
            ),
            BottomDock(
              child: AppButton(
                label: keepWords(
                  role != null
                      ? '${role.name} 역할로 $verb'
                      : _item.roles.isEmpty
                      ? verb
                      : '역할을 골라 주세요',
                ),
                onPressed: isReady && !_busy ? _send : null,
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// 지원하면 글쓴이에게 보이는 내 이름과 프로필.
class _MyProfile extends StatelessWidget {
  const _MyProfile(this.me);

  final Me me;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push('/members/${me.id}'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: Row(
              spacing: AppSpace.s14,
              children: [
                AvatarImage(me.avatar, size: 48),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(keepWords('내 프로필도 함께 보여 줘요'), style: textTheme.titleLarge),
                      Text(keepWords(AuthorDisplay.partial.nameOf(me)), style: textTheme.bodyMedium),
                      Text(keepWords('프로필을 공개했으면 글쓴이가 이름과 소개도 볼 수 있어요'), style: textTheme.bodyMedium),
                    ],
                  ),
                ),
                LineIcon(nextPath, size: 20, color: context.colors.fgSubtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
