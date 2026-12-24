import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/reading_room.dart';
import '../providers/reading_room_providers.dart';
import 'reading_rooms_page.dart';

const _seatSize = Size(35, 36);

/// 열람실 하나의 좌석 배치도.
class ReadingRoomPage extends ConsumerWidget {
  const ReadingRoomPage({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final map = ref.watch(readingRoomMapProvider(id));
    void reload() => ref.invalidate(readingRoomMapProvider(id));
    return BackScaffold(
      title: map.value?.name ?? '열람실',
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s20),
        children: [
          Loadable(
            value: map,
            onRetry: reload,
            builder: (map) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s16,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.s12,
                    children: [
                      Text(
                        '${map.seats.length}자리 가운데 ${freeLabel(map.seats.where((seat) => seat.free).length)}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const Row(
                        spacing: AppSpace.s16,
                        children: [
                          _Legend(free: true, label: '비어 있어요'),
                          _Legend(free: false, label: '앉을 수 없어요'),
                        ],
                      ),
                    ],
                  ),
                ),
                _SeatMap(map),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                  child: AppButton(label: '빈자리 다시 확인하기', neutral: true, onPressed: reload),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _seatBox(BuildContext context, bool free) => BoxDecoration(
  color: free ? context.colors.bgBrandWeak : context.colors.bgNeutralWeak,
  border: free ? Border.all(color: context.colors.fgBrand) : null,
  borderRadius: BorderRadius.circular(AppRadius.r2),
);

class _Legend extends StatelessWidget {
  const _Legend({required this.free, required this.label});

  final bool free;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.s6,
    children: [
      Container(width: 20, height: 20, decoration: _seatBox(context, free)),
      MutedText(label),
    ],
  );
}

/// 좌석 번호를 읽을 수 있는 크기로 두고 옆으로 민다.
class _SeatMap extends StatelessWidget {
  const _SeatMap(this.map);

  final ReadingRoomMap map;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      child: SizedBox(
        width: map.width,
        height: map.height,
        child: Stack(
          children: [
            for (final seat in map.seats)
              Positioned(
                left: seat.x,
                top: seat.y,
                width: _seatSize.width - 2,
                height: _seatSize.height - 2,
                child: Semantics(
                  label: '${seat.number}번, ${seat.free ? '비어 있어요' : '앉을 수 없어요'}',
                  excludeSemantics: true,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: _seatBox(context, seat.free),
                    child: Text(
                      '${seat.number}',
                      textScaler: TextScaler.noScaling,
                      style: style?.copyWith(color: seat.free ? context.colors.fgBrand : context.colors.fgSubtle),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
