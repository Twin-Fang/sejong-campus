import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/gathering.dart';
import '../gather_labels.dart';

const _maxDots = 10;
const _dotSize = 10.0;

/// 얇은 선으로 나눈 글의 줄들.
class GatherRows extends StatelessWidget {
  const GatherRows(this.items, {super.key, this.noteOf});

  final List<Gathering> items;

  /// 자리 대신 보일 말. 없으면 자리를 보인다.
  final String? Function(Gathering item)? noteOf;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, item) in items.indexed) ...[
        if (index > 0) const Divider(),
        GatherRow(item, note: noteOf?.call(item)),
      ],
    ],
  );
}

/// 글 한 줄: 종류 그림, 때, 제목, 곁들인 말, 자리.
class GatherRow extends StatelessWidget {
  const GatherRow(this.item, {super.key, this.note});

  final Gathering item;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isHot = !item.isClosed && isToday(item.deadline);
    return _Tappable(
      item: item,
      child: Row(
        spacing: AppSpace.s14,
        children: [
          LineIcon(item.type.icon, size: 26, color: item.isClosed ? colors.fgSubtle : null),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.timeText,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: AppFont.bold,
                    color: isHot ? colors.fgBrand : colors.fgMuted,
                  ),
                ),
                Text(
                  keepWords(item.title),
                  style: textTheme.titleLarge?.copyWith(color: item.isClosed ? colors.fgSubtle : null),
                ),
                if (item.aboutText.isNotEmpty) Text(keepWords(item.aboutText), style: textTheme.bodyMedium),
                const SizedBox(height: AppSpace.s6),
                if (note case final note?)
                  Text(
                    keepWords(note),
                    style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold, color: colors.fgBrand),
                  )
                else
                  _Seats(item),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 택시 한 줄. 도착이 이미 정해진 목록이면 때를, 여러 곳이 섞인 목록([showsPlace])이면 도착을 크게 적는다.
class TaxiRow extends StatelessWidget {
  const TaxiRow(this.item, {super.key, this.showsPlace = false, this.distance});

  final Gathering item;
  final bool showsPlace;

  /// 고른 곳에서 얼마나 떨어졌는지: "동서울터미널에서 약 2.2km".
  final String? distance;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final when = whenText(item.deadline);
    return _Tappable(
      item: item,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.s8,
            children: [
              Text(keepWords(showsPlace ? item.destination! : when), style: textTheme.titleLarge),
              if (showsPlace)
                Text(
                  when,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: AppFont.bold,
                    color: !item.isClosed && isToday(item.deadline) ? colors.fgBrand : null,
                  ),
                ),
            ],
          ),
          Text(keepWords('${item.departure}에서 떠나요'), style: textTheme.bodyLarge),
          if (distance case final distance?) Text(keepWords(distance), style: textTheme.bodyMedium),
          Text(keepWords(item.fareText), style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s6),
          _Seats(item),
        ],
      ),
    );
  }
}

class _Tappable extends StatelessWidget {
  const _Tappable({required this.item, required this.child});

  final Gathering item;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: () => context.push('$gatherPath/${item.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
          child: child,
        ),
      ),
    ),
  );
}

/// 모인 자리와 남은 자리.
class _Seats extends StatelessWidget {
  const _Seats(this.item);

  final Gathering item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final strong = Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold, color: colors.fgNeutral);
    return Wrap(
      spacing: AppSpace.s8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (item.capacity > _maxDots)
          Text('${item.capacity}명 중 ${item.participantCount}명', style: strong)
        else
          _SeatDots(count: item.participantCount, capacity: item.capacity),
        Text(
          item.seatsText,
          style: item.isClosed
              ? strong?.copyWith(color: colors.fgMuted)
              : item.seatsLeft == 1
              ? strong?.copyWith(color: colors.fgBrand)
              : strong,
        ),
      ],
    );
  }
}

/// 자리마다 점 하나. 찬 자리는 채운다.
class _SeatDots extends StatelessWidget {
  const _SeatDots({required this.count, required this.capacity});

  final int count;
  final int capacity;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s4,
      children: [
        for (var index = 0; index < capacity; index++)
          Container(
            width: _dotSize,
            height: _dotSize,
            decoration: BoxDecoration(
              color: index < count ? colors.fgNeutral : null,
              border: index < count ? null : Border.all(color: colors.fgSubtle, width: 1.5),
              borderRadius: BorderRadius.circular(AppRadius.r3),
            ),
          ),
      ],
    );
  }
}

/// 불러오는 동안의 줄들.
class GatherRowsSkeleton extends StatelessWidget {
  const GatherRowsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: '불러오고 있어요',
    child: Column(
      children: [
        for (var index = 0; index < 3; index++) const SkeletonRow(leading: 26, lines: [.3, .7, .5]),
      ],
    ),
  );
}
