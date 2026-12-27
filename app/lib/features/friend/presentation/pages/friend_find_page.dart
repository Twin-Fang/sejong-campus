import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/friend.dart';
import '../../friend_providers.dart';
import '../friend_labels.dart';
import '../widgets/student_row.dart';

const _closePath = 'M7 7l10 10M17 7 7 17';

/// 학번이나 이름의 전체로 학생을 찾아 친구를 신청한다. 횟수가 정해져 있어 적는 동안이 아니라 찾기를 눌렀을 때 찾는다.
class FriendFindPage extends ConsumerStatefulWidget {
  const FriendFindPage({super.key});

  @override
  ConsumerState<FriendFindPage> createState() => _FriendFindPageState();
}

class _FriendFindPageState extends ConsumerState<FriendFindPage> {
  final _keyword = TextEditingController();
  bool _busy = false;

  /// 찾기 전에는 null이다.
  List<Friend>? _found;

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final keyword = _keyword.text.trim();
    if (_busy || keyword.isEmpty) return;
    setState(() => _busy = true);
    await attempt(context, () async => _found = await ref.read(friendRepositoryProvider).search(keyword));
    if (mounted) setState(() => _busy = false);
  }

  /// 신청하거나, 상대가 먼저 신청했으면 받는다.
  Future<void> _ask(Friend one) async {
    final container = ProviderScope.containerOf(context);
    final repository = ref.read(friendRepositoryProvider);
    setState(() => _busy = true);
    await attempt(context, () async {
      final changed = await repository.request(one.memberId);
      _found = [for (final it in _found!) it.memberId == one.memberId ? changed : it];
      refreshFriends(container);
      if (!mounted) return;
      showNotice(
        context,
        changed.relation == FriendRelation.friend ? '${one.name} 님과 친구가 됐어요' : '${one.name} 님에게 친구를 신청했어요',
      );
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final found = _found;
    final me = currentOf(ref.watch(meProvider));
    return BackScaffold(
      title: '친구 찾기',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s24),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.s8,
                    children: [
                      ListenableBuilder(
                        listenable: _keyword,
                        builder: (_, _) => AppTextField(
                          hint: '학번이나 이름',
                          controller: _keyword,
                          autofocus: true,
                          maxLength: 100,
                          textInputAction: TextInputAction.search,
                          prefixIcon: const Center(widthFactor: 1, child: LineIcon(searchPath, size: 22)),
                          suffixIcon: _keyword.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: '지우기',
                                  onPressed: _keyword.clear,
                                  icon: const LineIcon(_closePath, size: 20),
                                ),
                          onSubmitted: (_) => _search(),
                        ),
                      ),
                      Text(keepWords('학번이나 이름을 끝까지 적으면 찾을 수 있어요.'), style: textTheme.bodyMedium),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s12),
                if (found == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                    child: AppButton(label: _busy ? '찾고 있어요' : '찾기', onPressed: _busy ? null : _search),
                  )
                else if (found.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
                    child: Text(keepWords('찾지 못했어요. 글자를 다시 확인하거나 친구의 QR을 찍어 보세요.'), style: textTheme.bodyLarge),
                  ),
                for (final one in found ?? const <Friend>[])
                  StudentRow(
                    avatar: one.avatar,
                    name: one.name,
                    about: one.about,
                    trailing: [
                      AppButton(
                        label: relationLabel(one.relation),
                        compact: true,
                        onPressed: switch (one.relation) {
                          FriendRelation.none || FriendRelation.received when !_busy => () => _ask(one),
                          _ => null,
                        },
                      ),
                    ],
                  ),
              ],
            ),
          ),
          // 키보드가 떠 있으면 찾은 학생이 보이게 치운다
          if (me != null && MediaQuery.viewInsetsOf(context).bottom == 0) ...[
            const SectionGap(),
            const SizedBox(height: AppSpace.s8),
            AppSwitchRow(
              label: '다른 학생이 나를 찾게 하기',
              description: '꺼도 QR로는 친구가 될 수 있어요',
              value: me.searchable,
              onChanged: (value) => attempt(
                context,
                () => ref.read(meProvider.notifier).save((repository) => repository.saveSearchable(value)),
              ),
            ),
            const SizedBox(height: AppSpace.s8),
          ],
        ],
      ),
    );
  }
}
