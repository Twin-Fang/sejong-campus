import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/message_view.dart';
import '../providers/campus_providers.dart';
import '../widgets/campus_view.dart';
import '../widgets/map_sheet.dart';

class MapPage extends ConsumerStatefulWidget {
  const MapPage({super.key, this.building});

  /// 주소의 ?building= 값(건물 이름). 공지 상세의 "지도에서 보기"로 왔을 때 있다.
  final String? building;

  @override
  ConsumerState<MapPage> createState() => _MapPageState();
}

class _MapPageState extends ConsumerState<MapPage> {
  // 시트가 보여 주는 건물. 시트가 이 화면보다 오래 남을 수 있어 dispose하지 않는다
  final _selected = ValueNotifier<String?>(null);
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    _openFromAddress();
  }

  @override
  void didUpdateWidget(MapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.building != oldWidget.building) _openFromAddress();
  }

  void _openFromAddress() {
    final name = widget.building;
    if (name == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final geometry = await ref.read(campusGeometryProvider.future);
      if (!mounted) return;
      // 같은 건물을 다시 가리켜도 열리게 주소에서 지운다
      context.go('/map');
      if (geometry.buildings.any((b) => b.name == name)) await _open(name);
    });
  }

  Future<void> _open(String? building) async {
    _selected.value = building;
    if (_sheetOpen) return;
    _sheetOpen = true;
    await showAppBottomSheet<void>(context, builder: (_) => MapSheet(selected: _selected));
    _sheetOpen = false;
    _selected.value = null;
  }

  @override
  Widget build(BuildContext context) {
    final geometry = ref.watch(campusGeometryProvider);
    final campus = ref.watch(campusProvider);
    final data = geometry.value;
    if (data == null) {
      return geometry.hasError
          ? MessageView(
              message: errorMessageOf(geometry.error!),
              actionLabel: '다시 시도하기',
              onAction: () => ref.invalidate(campusGeometryProvider),
            )
          : const SizedBox.expand();
    }

    final now = campus.value?.now ?? const [];
    final colors = context.colors;
    final failed = campus.hasError && !campus.isLoading;
    return Stack(
      children: [
        Positioned.fill(
          child: ValueListenableBuilder(
            valueListenable: _selected,
            builder: (context, selected, _) => CampusView(
              geometry: data,
              live: {for (final event in now) ...event.buildings},
              // 지금 같은 행사가 열리는 다른 건물도 함께 짚는다
              selected: {
                ?selected,
                for (final event in now)
                  if (event.buildings.contains(selected)) ...event.buildings,
              },
              onPick: _open,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(
                  '© OpenStreetMap contributors',
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.fgSubtle),
                ),
                if (failed) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.bgDefault,
                      borderRadius: BorderRadius.circular(AppRadius.r4),
                    ),
                    child: Text(
                      errorMessageOf(campus.error!),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                  AppButton(label: '다시 시도하기', onPressed: () => ref.invalidate(campusProvider)),
                ] else
                  Center(
                    child: FilledButton(
                      onPressed: () => _open(null),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.fgNeutral,
                        foregroundColor: colors.bgDefault,
                        textStyle: Theme.of(context).textTheme.labelLarge,
                        minimumSize: const Size(0, 48),
                      ),
                      child: const Text('오늘의 캠퍼스 보기'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
