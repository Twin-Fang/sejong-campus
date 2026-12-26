import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../club/presentation/widgets/club_member_view.dart' show OneRequest;
import '../../../club/presentation/widgets/club_parts.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../domain/entities/official.dart';
import '../../domain/repositories/official_repository.dart';
import '../../official_providers.dart';
import '../official_labels.dart';
import '../providers/official_data_providers.dart';
import '../widgets/add_operator_sheet.dart';
import '../widgets/official_view.dart';

const _title = '운영자 관리';

/// 단체를 맡은 학생. 대표만 바꾸고, 동아리는 동아리 화면에서 바꾼다.
class OfficialOperatorsPage extends StatelessWidget {
  const OfficialOperatorsPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => OfficialView(id: id, title: _title, builder: _Operators.new);
}

class _Operators extends ConsumerStatefulWidget {
  const _Operators(this.account);

  final OfficialProfile account;

  @override
  ConsumerState<_Operators> createState() => _OperatorsState();
}

class _OperatorsState extends ConsumerState<_Operators> with OneRequest {
  OfficialProfile get _account => widget.account;

  OfficialRepository get _repository => ref.read(officialRepositoryProvider);

  /// 실패해도 다시 받는다. 그사이 대표가 바뀌었거나 내가 빠졌을 수 있다.
  Future<bool> _act(Future<void> Function() action, String done) async {
    final container = ProviderScope.containerOf(context);
    final changed = await send(action);
    refreshOfficial(container);
    if (changed && mounted) showNotice(context, done);
    return changed;
  }

  Future<void> _change(OfficialOperator operator) async {
    final handsOver = await showChoiceSheet(
      context,
      title: '${operator.name} 님',
      choices: const [
        (value: true, label: '대표 넘기기', detail: '나는 운영자로 남아요'),
        (value: false, label: '운영자에서 빼기', detail: '올린 글은 단체에 남아요'),
      ],
    );
    if (handsOver == null || !mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      title: handsOver ? '${operator.name} 님에게 대표를 넘길까요?' : '${operator.name} 님을 뺄까요?',
      message: handsOver ? '나는 운영자로 남아요. 다시 대표가 되려면 새 대표가 넘겨 줘야 해요.' : '바로 올릴 수 없게 돼요. 지금까지 올린 글은 단체에 남아요.',
      confirmLabel: handsOver ? '대표 넘기기' : '운영자에서 빼기',
    );
    if (!confirmed || !mounted) return;
    await _act(
      () => handsOver
          ? _repository.changeLeader(_account.id, operator.memberId)
          : _repository.removeOperator(_account.id, operator.memberId),
      handsOver ? '${operator.name} 님이 대표가 됐어요' : '${operator.name} 님을 뺐어요',
    );
  }

  Future<void> _add() async {
    final container = ProviderScope.containerOf(context);
    final added = await showAppBottomSheet<String>(context, builder: (_) => AddOperatorSheet(_account));
    if (added == null || !mounted) return;
    refreshOfficial(container);
    showNotice(context, '$added 님을 넣었어요');
  }

  Future<void> _quit() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '운영자를 그만할까요?',
      message: '${_account.name} 이름으로 더 올릴 수 없어요. 올린 글은 단체에 남아요.',
      confirmLabel: '그만하기',
    );
    if (!confirmed || !mounted) return;
    if (!await _act(() => _repository.resign(_account.id), '운영자를 그만했어요') || !mounted) return;
    // 뒤에 있는 프로필은 다시 받아 학생이 보는 모습이 된다
    context.canPop() ? context.pop() : context.go(accountPath(_account.id));
  }

  @override
  Widget build(BuildContext context) {
    final provider = officialOperatorsProvider(_account.id);
    final async = ref.watch(provider), operators = currentOf(async);
    final OfficialProfile(:id, :isClub, :leader, :open) = _account;
    // 운영자에서 빠지면 명단도 볼 수 없다
    final failed = async.hasError && !async.isLoading;
    return BackScaffold(
      title: _title,
      subtitle: _account.name,
      body: failed
          ? MessageView.error(async.error!, title: '운영자를 불러오지 못했어요', onRetry: () => ref.invalidate(provider))
          : operators == null
          ? const SkeletonList(row: SkeletonRow(leading: 44))
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpace.s20),
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          keepWords('${operators.length}명이 함께 올리고 있어요'),
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      ClubNote(
                        isClub
                            ? '회장, 부회장, 운영진이 바로 올릴 수 있어요. 동아리 화면에서 역할을 바꾸면 여기도 바뀌어요.'
                            : leader
                            ? '운영자를 넣고 뺄 수 있어요. 누가 올렸는지는 같은 단체의 운영자만 알 수 있고 다른 학생에게는 보이지 않아요.'
                            : '운영자를 넣고 빼는 일은 대표가 해요.',
                      ),
                      const SizedBox(height: AppSpace.s8),
                      for (final operator in operators)
                        ClubTapRow(
                          title: '${operator.name}${operator.me ? ' (나)' : ''}',
                          about: operator.role,
                          lead: AvatarImage(operator.avatar, size: 44),
                          onTap: null,
                          trailing: leader && !operator.me
                              ? Semantics(
                                  container: true,
                                  button: true,
                                  label: '${operator.name} 님 바꾸기',
                                  excludeSemantics: true,
                                  onTap: isBusy ? null : () => _change(operator),
                                  child: AppButton(
                                    label: '바꾸기',
                                    neutral: true,
                                    compact: true,
                                    onPressed: isBusy ? null : () => _change(operator),
                                  ),
                                )
                              : null,
                        ),
                      const Divider(),
                      if (isClub)
                        ClubTapRow(title: '동아리 화면으로 가기', onTap: () => context.push('/clubs/$id'))
                      else if (open)
                        ClubTapRow(title: '로고와 소개 고치기', onTap: () => context.push('${accountPath(id)}/edit')),
                    ],
                  ),
                ),
                if (!isClub)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
                    child: leader
                        ? AppButton(label: '운영자 넣기', onPressed: isBusy ? null : _add)
                        : AppButton(label: '운영자 그만하기', neutral: true, onPressed: isBusy ? null : _quit),
                  ),
              ],
            ),
    );
  }
}
