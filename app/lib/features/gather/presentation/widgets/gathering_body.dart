import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../market/presentation/market_labels.dart' show agoWith;
import '../../../market/presentation/widgets/detail_body.dart' show DetailFacts, DetailTip;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/gathering.dart';
import '../gather_labels.dart';
import 'fare_shares.dart';
import 'gather_fields.dart' show clockPath, nextPath;
import 'gather_people.dart';

const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);
const _pinPath =
    'M12 20.5s-6.5-5.6-6.5-10.5a6.5 6.5 0 0 1 13 0c0 4.9-6.5 10.5-6.5 10.5ZM12 8a2 2 0 1 0 0 4a2 2 0 1 0 0-4';

/// 글의 내용. 아래의 버튼은 화면이 놓는다.
class GatheringBody extends StatelessWidget {
  const GatheringBody({
    super.key,
    required this.detail,
    required this.busy,
    required this.onMeet,
    required this.onRemove,
    required this.onRestore,
  });

  final GatherDetail detail;

  /// 서버에 보내는 동안 버튼을 막는다.
  final bool busy;

  /// 함께하는 학생과 약속 시간을 정하러 간다.
  final VoidCallback onMeet;
  final ValueChanged<GatherMember> onRemove;
  final ValueChanged<GatherRemoved> onRestore;

  Gathering get _item => detail.item;
  bool get _isInside => _item.isMine || _item.isJoined;
  bool get _isTogether => _isInside && _item.participantCount > 1;

  @override
  Widget build(BuildContext context) {
    final item = _item, state = item.state;
    final textTheme = Theme.of(context).textTheme;
    final canStillPick =
        item.isMine && item.isApproval && !item.isFinished && !item.hasMet && !item.isFull && item.isOver;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: _side,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StateLabel(state.label, active: state.isOn),
              if (item.type == GatherType.taxi)
                _Route(departure: item.departure!, destination: item.destination!)
              else
                Semantics(header: true, child: Text(keepWords(item.title), style: textTheme.headlineSmall)),
            ],
          ),
        ),
        if (item.type.isMeeting) _when(context),
        if (detail.content.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
            child: Text(keepWords(detail.content), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular)),
          ),
        DetailFacts(_facts(context)),
        if (item.type == GatherType.meal)
          DetailTip('먹은 만큼 각자 내요.${item.isClosed ? '' : ' ${_pastText(item.deadline)} 지나면 모집을 마쳐요.'}'),
        const SizedBox(height: AppSpace.s24),
        if (detail.application case final application?) ...[
          const SectionGap(),
          _Part(title: '내가 보낸 지원', children: [_applicationFacts(context, application)]),
        ],
        const SectionGap(),
        _people(context),
        if (detail.removedMembers case final removed when removed.isNotEmpty && !item.isFinished && !item.hasMet) ...[
          const SectionGap(),
          _Part(
            title: '내보낸 학생 ${removed.length}명',
            children: [RemovedMembers(removed, onRestore: onRestore, busy: busy)],
          ),
        ],
        if (item.fare case final fare?) ...[const SectionGap(), _fare(context, fare)],
        if (_isTogether && !item.type.isMeeting) ...[const SectionGap(), _MeetRow(onTap: busy ? null : onMeet)],
        if (canStillPick) const DetailTip('지원받는 날이 지났어요. 지원한 학생은 모집을 마치기 전까지 고를 수 있어요.'),
      ],
    );
  }

  /// 만나는 때와 곳.
  Widget _when(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      color: context.colors.bgBrandWeak,
      margin: const EdgeInsets.only(top: AppSpace.s16),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
      child: Column(
        spacing: AppSpace.s10,
        children: [
          for (final (icon, text, style) in [
            (clockPath, whenText(_item.deadline), textTheme.headlineMedium),
            (_pinPath, _item.place, textTheme.bodyLarge),
          ])
            Row(
              spacing: AppSpace.s12,
              children: [
                LineIcon(icon, color: context.colors.fgBrand),
                Expanded(child: Text(keepWords(text), style: style)),
              ],
            ),
        ],
      ),
    );
  }

  List<(String, Widget)> _facts(BuildContext context) {
    final item = _item;
    final textTheme = Theme.of(context).textTheme;
    Widget text(String value) => Text(keepWords(value), style: textTheme.bodyLarge);
    return [
      if (!item.type.isMeeting) ('언제까지', text(item.timeText)),
      if (!item.type.isMeeting && item.place.isNotEmpty) ('모이는 때와 곳', text(item.place)),
      if (item.type == GatherType.course) ('과목', text(item.aboutText)),
      if (item.isApproval && !_isInside && !item.isApplied && !item.isRemoved)
        ('지원', text(item.applicantCount > 0 ? '${item.applicantCount}명이 해보겠다고 했어요' : '첫 번째로 지원해 보세요')),
      (
        '올린 학생',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            text(item.isMine ? '나' : item.author),
            Text(agoWith(item.createdAt, '올렸어요'), style: textTheme.bodyMedium),
          ],
        ),
      ),
    ];
  }

  Widget _applicationFacts(BuildContext context, ({String? roleId, String message}) application) {
    final style = Theme.of(context).textTheme.bodyLarge;
    final role = _item.roles.where((role) => role.id == application.roleId).firstOrNull;
    return DetailFacts([
      if (role != null) ('역할', Text(keepWords(role.name), style: style)),
      ('한마디', Text(keepWords(application.message), style: style)),
    ], padding: EdgeInsets.zero);
  }

  Widget _people(BuildContext context) {
    final item = _item;
    final showsTeam = !item.isApproval || _isInside;
    return _Part(
      title: _isTogether && (item.isClosed || item.isApproval)
          ? '${item.participantCount}명이 ${item.type == GatherType.taxi && item.hasMet ? '같이 탔어요' : '함께해요'}'
          : item.seatsText,
      children: [
        if (item.roles.isNotEmpty) RoleProgress(item.roles),
        if (item.roles.isNotEmpty && showsTeam) const SizedBox(height: AppSpace.s24),
        if (showsTeam)
          GatherTeam(
            detail: detail,
            showsEmpty: !item.isClosed && item.roles.isEmpty,
            onRemove: item.isMine && !item.hasMet ? onRemove : null,
            busy: busy,
          )
        else if (item.roles.isEmpty)
          Text('${item.capacity}명 가운데 ${item.participantCount}명이 모였어요.', style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }

  Widget _fare(BuildContext context, int fare) {
    final people = _item.participantCount;
    // 아직 타지 않았으면 내가 탔을 때의 인원을 강조한다
    final now = _isInside || _item.isClosed ? people : people + 1;
    return _Part(
      title: '예상 요금 ${wonText(fare)}',
      children: [
        if (_item.hasMet && people > 1)
          Text.rich(
            TextSpan(
              text: '$people명이 나누면 한 사람 ',
              children: [
                TextSpan(
                  text: wonText(shareOf(fare, people)),
                  style: const TextStyle(fontWeight: AppFont.extraBold),
                ),
                const TextSpan(text: '이에요.'),
              ],
            ),
            style: Theme.of(context).textTheme.bodyLarge,
          )
        else
          FareShares(fare: fare, capacity: _item.capacity, now: now < 2 ? 2 : now),
        const SizedBox(height: AppSpace.s12),
        const FareNote(),
      ],
    );
  }
}

/// "12:00가", "12:30이". 정각은 "시"로, 나머지는 "분"으로 읽는다.
String _pastText(DateTime at) => '${clockText(at)}${seoulTime(at).minute == 0 ? '가' : '이'}';

class _Part extends StatelessWidget {
  const _Part({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(keepWords(title), style: Theme.of(context).textTheme.titleLarge)),
        const SizedBox(height: AppSpace.s14),
        ...children,
      ],
    ),
  );
}

/// 택시의 출발과 도착.
class _Route extends StatelessWidget {
  const _Route({required this.departure, required this.destination});

  final String departure;
  final String destination;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpace.s12),
        child: Column(
          children: [_stop(context, '출발', departure, hasLine: true), _stop(context, '도착', destination, hasLine: false)],
        ),
      ),
    ),
  );

  Widget _stop(BuildContext context, String label, String place, {required bool hasLine}) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s14,
        children: [
          Column(
            children: [
              const SizedBox(height: AppSpace.s6),
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasLine ? null : colors.fgBrand,
                  border: hasLine ? Border.all(color: colors.fgNeutral, width: 3) : null,
                ),
              ),
              if (hasLine) Expanded(child: Container(width: 1.5, color: colors.fgSubtle)),
            ],
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: hasLine ? AppSpace.s16 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: textTheme.bodyMedium),
                  Text(keepWords(place), style: textTheme.headlineSmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 함께하게 된 뒤 약속 시간을 정하러 가는 줄.
class _MeetRow extends StatelessWidget {
  const _MeetRow({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s20),
            child: Row(
              spacing: AppSpace.s14,
              children: [
                const LineIcon(calendarPath, size: 26),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('약속 시간 정하기', style: textTheme.titleLarge),
                      Text(keepWords('되는 시간을 모아 첫 만남을 잡아요'), style: textTheme.bodyMedium),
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
