import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../domain/entities/market_item.dart';

const _seatSize = 64.0;
const _columns = 4;

typedef _Seat = ({Avatar avatar, String name, String? note});

/// 같이 먹는 자리. 온 학생은 캐릭터로, 남은 자리는 점선 칸으로 보인다.
class MealSeats extends ConsumerWidget {
  const MealSeats({super.key, required this.detail});

  final MarketDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MarketDetail(:item, :participants) = detail;
    final myAvatar = ref.watch(meProvider).value?.avatar ?? Avatar.gate;
    // 참여한 학생을 주지 않는 서버에서는 이름과 캐릭터를 아는 자리만 채운다
    final seats = <_Seat>[
      (avatar: detail.authorAvatar, name: _shortName(item.author), note: '글쓴이'),
      if (item.joined && participants.isEmpty) (avatar: myAvatar, name: '나', note: null),
      for (final one in participants) (avatar: one.avatar, name: _shortName(one.name), note: null),
    ];
    final cells = [
      for (var index = 0; index < item.capacity!; index++)
        if (index < seats.length)
          _cell(context, AvatarImage(seats[index].avatar, size: _seatSize), seats[index].name, seats[index].note)
        else if (index < item.participantCount)
          _cell(context, const AvatarImage(Avatar.gate, size: _seatSize), '참여했어요', null)
        else
          _cell(context, const _EmptySeat(), null, '빈자리'),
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

  Widget _cell(BuildContext context, Widget picture, String? name, String? note) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        children: [
          picture,
          const SizedBox(height: AppSpace.s8),
          if (name != null)
            Text(
              name,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: context.colors.fgNeutral),
            ),
          if (note != null)
            Text(
              note,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(color: context.colors.fgMuted),
            ),
        ],
      ),
    );
  }

  /// "24학번 숲환경학과 한**"에서 학과를 뺀다. 칸이 좁다.
  static String _shortName(String author) {
    final words = author.split(' ');
    return words.length > 2 ? '${words.first} ${words.last}' : author;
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
