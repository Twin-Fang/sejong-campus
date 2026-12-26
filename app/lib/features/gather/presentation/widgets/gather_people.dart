import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../market/presentation/widgets/people_count.dart';
import '../../domain/entities/gathering.dart';
import '../gather_labels.dart';

const _seatSize = 64.0;
const _columns = 4;

// 이보다 많이 모으면 빈자리를 그리지 않는다
const _maxSeats = 12;

/// 함께하는 학생. [showsEmpty]면 남은 자리도 점선 칸으로 그린다.
class GatherTeam extends StatelessWidget {
  const GatherTeam({super.key, required this.detail, this.joining = const [], this.showsEmpty = false});

  final GatherDetail detail;

  /// 글쓴이가 고르고 있는 학생.
  final List<GatherMember> joining;
  final bool showsEmpty;

  @override
  Widget build(BuildContext context) {
    final item = detail.item;
    final cells = [
      _cell(context, detail.authorAvatar, item.isMine ? '나' : seatName(item.author), '글쓴이'),
      for (final one in [...detail.members, ...joining])
        _cell(context, one.avatar, one.isMe ? '나' : seatName(one.name), one.role),
      if (showsEmpty && item.capacity <= _maxSeats)
        for (var index = item.participantCount; index < item.capacity; index++) _cell(context, null, null, '빈자리'),
    ];
    // 글자를 크게 쓰면 이름이 들어가게 한 줄에 둘씩 놓는다
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 2 : _columns;
    return Column(
      spacing: AppSpace.s14,
      children: [
        for (var start = 0; start < cells.length; start += columns)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s8,
            children: [
              for (var index = start; index < start + columns; index++)
                Expanded(child: index < cells.length ? cells[index] : const SizedBox()),
            ],
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, Avatar? avatar, String? name, String? note) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        children: [
          if (avatar == null) const _EmptySeat() else AvatarImage(avatar, size: _seatSize),
          const SizedBox(height: AppSpace.s8),
          if (name != null)
            Text(
              name,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: context.colors.fgNeutral),
            ),
          if (note != null)
            Text(
              keepWords(note),
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(color: context.colors.fgMuted),
            ),
        ],
      ),
    );
  }
}

class _EmptySeat extends StatelessWidget {
  const _EmptySeat();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size.square(_seatSize), painter: _DashedBox(context.colors.fgSubtle));
}

class _DashedBox extends CustomPainter {
  const _DashedBox(this.color);

  static const _dash = 4.0;

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(1), Radius.circular(size.width * .24)));
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash * 2) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBox old) => old.color != color;
}

/// 역할마다 모인 수.
class RoleProgress extends StatelessWidget {
  const RoleProgress(this.roles, {super.key});

  final List<GatherRole> roles;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s20,
      children: [
        for (final role in roles)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s8,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpace.s8,
                children: [
                  Text(keepWords(role.name), style: textTheme.bodyLarge),
                  Text(
                    role.count >= role.capacity
                        ? '모두 모였어요'
                        : role.count > 0
                        ? '${role.capacity}명 중 ${role.count}명'
                        : '${role.capacity}명을 찾아요',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
              PeopleBar(count: role.count, capacity: role.capacity),
            ],
          ),
      ],
    );
  }
}
