import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../chat/presentation/chat_labels.dart' show shortName;
import '../../../community/presentation/community_labels.dart';
import '../../../market/presentation/market_labels.dart' show agoWith, seatsLeftText;
import '../../../market/presentation/widgets/bottom_dock.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/gathering.dart';
import '../../gather_providers.dart';
import '../gather_labels.dart';
import '../providers/gather_data_providers.dart';
import '../widgets/gather_fields.dart' show PickMark;
import '../widgets/gather_loader.dart';
import '../widgets/gather_people.dart';

/// 글쓴이가 함께할 학생 고르기. 역할마다 남은 자리만큼 고르고, 나눠서 골라도 된다.
class PickPage extends StatelessWidget {
  const PickPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => GatherLoader(
    id: id,
    title: '함께할 학생 고르기',
    mineOnly: true,
    builder: (_, detail) => _Pick(detail: detail),
  );
}

typedef _Group = ({String name, int left, List<GatherApplicant> people});

class _Pick extends ConsumerStatefulWidget {
  const _Pick({required this.detail});

  final GatherDetail detail;

  @override
  ConsumerState<_Pick> createState() => _PickState();
}

class _PickState extends ConsumerState<_Pick> {
  Set<String> _picked = const {};
  bool _busy = false;

  Gathering get _item => widget.detail.item;

  List<_Group> get _groups => _item.roles.isEmpty
      ? [(name: '지원한 학생', left: _item.seatsLeft, people: widget.detail.applicants)]
      : [
          for (final role in _item.roles)
            (
              name: role.name,
              left: role.capacity - role.count,
              people: [
                for (final one in widget.detail.applicants)
                  if (one.roleId == role.id) one,
              ],
            ),
        ].where((group) => group.people.isNotEmpty).toList();

  List<GatherApplicant> get _chosen => [
    for (final one in widget.detail.applicants)
      if (_picked.contains(one.id)) one,
  ];

  /// 자리가 하나뿐이면 다른 학생을 고를 때 바꾼다.
  void _toggle(GatherApplicant one, _Group group) {
    AppHaptics.select();
    final others = {for (final other in group.people) other.id};
    setState(
      () => _picked = _picked.contains(one.id)
          ? _picked.difference({one.id})
          : {...group.left == 1 ? _picked.difference(others) : _picked, one.id},
    );
  }

  bool _canPick(GatherApplicant one, _Group group) {
    if (_picked.contains(one.id) || group.left == 1) return true;
    return group.people.where((other) => _picked.contains(other.id)).length < group.left;
  }

  Future<void> _send() async {
    final count = _chosen.length;
    setState(() => _busy = true);
    final sent = await attempt(context, () => ref.read(gatherRepositoryProvider).select(_item.id, [..._picked]));
    if (!mounted) return;
    // 그사이 지원을 취소한 학생이 있을 수 있어 실패해도 다시 받는다
    refreshGather(ref, _item.id);
    if (sent) {
      AppHaptics.success();
      showNotice(context, '$count명과 함께해요');
      context.canPop() ? context.pop() : context.go('$gatherPath/${_item.id}');
      return;
    }
    setState(() {
      _busy = false;
      _picked = const {};
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final chosen = _chosen, count = widget.detail.applicants.length;
    final names = chosen.take(2).map((one) => '${shortName(one.name)} 님').join(', ');
    return BackScaffold(
      title: '함께할 학생 고르기',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.s4,
                    children: [
                      Semantics(header: true, child: Text(keepWords('누구와 함께할까요?'), style: textTheme.headlineMedium)),
                      Text(
                        keepWords(
                          count > 0
                              ? '$count명이 해보겠다고 했어요. ${_item.timeText}${_item.type.isMeeting ? '에 만나요' : ' 모아요'}.'
                              : '지원한 학생이 생기면 알려 드려요.',
                        ),
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                if (count > 0)
                  for (final group in _groups) ...[_groupPart(group), const SectionGap()],
                Padding(
                  padding: const EdgeInsets.all(AppSpace.s20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.s14,
                    children: [
                      Text('우리 팀', style: textTheme.titleLarge),
                      GatherTeam(
                        detail: widget.detail,
                        joining: [
                          for (final one in chosen)
                            (
                              id: one.id,
                              name: one.name,
                              avatar: one.avatar,
                              role: _item.roles.where((role) => role.id == one.roleId).firstOrNull?.name,
                              isMe: false,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          BottomDock(
            note: '고르면 단체 채팅방에 들어와요.',
            child: AppButton(
              label: keepWords(
                chosen.isEmpty
                    ? '함께할 학생을 골라 주세요'
                    : '$names${chosen.length > 2 ? ' 외 ${chosen.length - 2}명' : ''}과 함께하기',
              ),
              onPressed: chosen.isEmpty || _busy ? null : _send,
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupPart(_Group group) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, AppSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.s8,
            children: [
              Semantics(header: true, child: Text(keepWords(group.name), style: textTheme.titleLarge)),
              Text(seatsLeftText(group.left), style: textTheme.bodyMedium),
            ],
          ),
          for (final (index, one) in group.people.indexed) ...[
            if (index > 0) const Divider(),
            _Applicant(
              one: one,
              isPicked: _picked.contains(one.id),
              onTap: _busy || !_canPick(one, group) ? null : () => _toggle(one, group),
            ),
          ],
        ],
      ),
    );
  }
}

class _Applicant extends StatelessWidget {
  const _Applicant({required this.one, required this.isPicked, required this.onTap});

  final GatherApplicant one;
  final bool isPicked;

  /// 자리가 없어 더 고를 수 없으면 null이다.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final words = one.name.split(' ');
    final major = words.length > 2 ? words.sublist(1, words.length - 1).join(' ') : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MergeSemantics(
          child: Semantics(
            checked: isPicked,
            enabled: onTap != null,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpace.s14, bottom: AppSpace.s8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s14,
                  children: [
                    AvatarImage(one.avatar, size: 48),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(seatName(one.name), style: textTheme.titleLarge),
                          Text(
                            keepWords([?major, agoWith(one.appliedAt, '지원했어요')].join(' · ')),
                            style: textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpace.s6),
                          Text(keepWords(one.message), style: textTheme.bodyLarge),
                        ],
                      ),
                    ),
                    PickMark(isPicked: isPicked, isEnabled: onTap != null),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (one.profileId case final profileId?)
          Padding(
            padding: const EdgeInsets.only(left: 62, bottom: AppSpace.s8),
            child: AppLinkButton(label: '프로필 보기', onPressed: () => context.push('/members/$profileId')),
          ),
      ],
    );
  }
}
