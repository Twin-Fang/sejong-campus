import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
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
  // 지도에서 고른 건물. 시트를 닫아도 남는다. 닫히는 시트가 아직 볼 수 있어 dispose하지 않는다
  final _selected = ValueNotifier<String?>(null);
  bool _sheetOpen = false;
  Route<Object?>? _sheetRoute;

  late final GoRouter _router;
  late final AppLifecycleListener _lifecycle;
  late bool _onMap;

  // 시트 뒤에서 공지를 띄워도 주소는 /map이다
  bool get _atMap => _router.routerDelegate.currentConfiguration.uri.path == '/map';

  @override
  void initState() {
    super.initState();
    _router = GoRouter.of(context);
    _onMap = _atMap;
    _router.routerDelegate.addListener(_onRoute);
    // 탭 화면은 계속 살아 있어서, 다시 볼 때 직접 새로 받는다
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_atMap) _refetch();
      },
    );
    _openFromAddress();
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_onRoute);
    _lifecycle.dispose();
    _closeSheet();
    super.dispose();
  }

  void _onRoute() {
    if (_atMap == _onMap) return;
    _onMap = _atMap;
    if (_onMap) {
      _refetch();
    } else {
      _closeSheet();
    }
  }

  // 새로 받는 동안에는 앞서 받은 것이 그대로 보인다
  void _refetch() {
    if (!ref.read(campusProvider).isLoading) ref.invalidate(campusProvider);
  }

  // 시트는 앱 전체 위에 떠서 지도를 떠나도 남는다
  void _closeSheet() {
    final route = _sheetRoute;
    if (route == null) return;
    // 화면을 치우는 중에는 내비게이터를 바꿀 수 없다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator!.removeRoute(route);
    });
  }

  @override
  void didUpdateWidget(MapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.building != oldWidget.building) _openFromAddress();
  }

  void _openFromAddress() {
    final name = widget.building;
    if (name == null || name.isEmpty) return;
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
    _refetch();
    await showAppBottomSheet<void>(
      context,
      builder: (sheetContext) {
        _sheetRoute = ModalRoute.of(sheetContext);
        return MapSheet(selected: _selected);
      },
    );
    _sheetOpen = false;
    _sheetRoute = null;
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

    final now = campus.value?.split().now ?? const [];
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
              focus: selected,
              onPick: _open,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s12, 0, AppSpace.s12, AppSpace.s12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s8,
              children: [
                Text(
                  '© OpenStreetMap contributors',
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.fgSubtle),
                ),
                if (failed) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpace.s12),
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
