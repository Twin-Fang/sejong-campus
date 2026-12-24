import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/ask_login.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../classroom/domain/entities/classroom.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../domain/entities/campus_event.dart';
import '../providers/campus_providers.dart';

/// 바텀시트의 내용. [selected]가 null이면 오늘의 캠퍼스, 아니면 그 건물이다.
class MapSheet extends ConsumerWidget {
  const MapSheet({super.key, required this.selected});

  final ValueNotifier<String?> selected;

  void _open(String? building) => selected.value = building;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .6),
      child: ValueListenableBuilder(
        valueListenable: selected,
        builder: (context, building, _) => SingleChildScrollView(
          // 건물을 바꾸면 맨 위부터 보인다
          key: ValueKey(building),
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [if (building == null) _Today(onOpen: _open) else _Building(name: building, onOpen: _open)],
          ),
        ),
      ),
    );
  }
}

// 행사 줄 아래에 붙는 말: 시각을 모르면 게시일, 내 관심 분야면 그 분야
List<String> _notes(CampusEvent event, List<NoticeCategory> interests) => [
  if (!event.timeKnown) postedLabel(event.postedAt),
  if (interests.contains(event.category)) '내 관심: ${event.category.label}',
];

class _Today extends ConsumerWidget {
  const _Today({required this.onOpen});

  final ValueChanged<String?> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campus = ref.watch(campusProvider);
    final geometry = ref.watch(campusGeometryProvider).requireValue;
    final interests = ref.watch(meProvider).value?.interests ?? const [];
    final data = campus.value;
    final (:now, :upcoming) = data?.split() ?? (now: const <CampusEvent>[], upcoming: const <CampusEvent>[]);
    final failed = campus.hasError && !campus.isLoading;
    final textTheme = Theme.of(context).textTheme;

    List<Widget> group(String title, List<CampusEvent> events, String Function(CampusEvent) when) => [
      if (events.isNotEmpty) _Heading(title),
      for (final event in events)
        _EventRow(
          when: when(event),
          title: event.title,
          onTap: () => onOpen(event.buildings.first),
          children: [
            Text([event.buildings.join(' · '), ..._notes(event, interests)].join(' · ')),
          ],
        ),
    ];

    String counts(String name) => [
      (now.where((e) => e.buildings.contains(name)).length, '지금 진행 중'),
      (upcoming.where((e) => e.buildings.contains(name)).length, '다가오는 행사'),
      (data!.noticeCounts[name] ?? 0, '공지'),
    ].where((c) => c.$1 > 0).map((c) => '${c.$2} ${c.$1}건').join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('오늘의 캠퍼스', style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s22)),
        // 다시 받지 못해도 앞서 받은 것은 그대로 보여 준다
        if (failed) _Failure(error: campus.error!, onRetry: () => ref.invalidate(campusProvider)),
        if (data == null) ...[
          if (!failed) const _Loading(),
        ] else ...[
          const SizedBox(height: AppSpace.s4),
          Text('건물을 누르거나 아래에서 골라 보세요.', style: textTheme.bodyMedium),
          const _ClassroomLink(),
          if (data.events.isEmpty && data.noticeCounts.values.every((n) => n == 0))
            const _Empty('아직 건물에 이어진 행사나 공지가 없어요.'),
          ...group('지금 진행 중', now, eventWhen),
          ...group('다가오는 행사', upcoming, eventStart),
          const SizedBox(height: AppSpace.s16),
          const Divider(),
          // 지도를 누르지 않고도 모든 건물에 닿는 길
          ExpansionTile(
            key: const PageStorageKey('buildings'),
            title: Text('건물 전체 보기', style: textTheme.bodyLarge),
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final building in geometry.buildings.where((b) => b.name.isNotEmpty))
                InkWell(
                  onTap: () => onOpen(building.name),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          [if (building.number != null) '${building.number}', building.name].join(' '),
                          style: textTheme.bodyLarge,
                        ),
                        if (counts(building.name).isNotEmpty) Text(counts(building.name), style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Building extends ConsumerWidget {
  const _Building({required this.name, required this.onOpen});

  final String name;
  final ValueChanged<String?> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campus = ref.watch(campusProvider);
    final notices = ref.watch(buildingNoticesProvider(name));
    // 받지 못하면 편의시설 구역만 보이지 않는다
    final facilities = (ref.watch(facilitiesProvider).value ?? const []).where((f) => f.building == name);
    final interests = ref.watch(meProvider).value?.interests ?? const [];
    final data = campus.value;
    final split = data?.split();
    final rows = notices.value;
    final textTheme = Theme.of(context).textTheme;
    final muted = context.colors.fgMuted;
    final failed = [campus, notices].where((v) => v.hasError && !v.isLoading).firstOrNull;

    List<Widget> group(String title, List<CampusEvent> events, String Function(CampusEvent) when) {
      final here = events.where((e) => e.buildings.contains(name)).toList();
      return [
        if (here.isNotEmpty) _Heading(title),
        for (final event in here)
          _EventRow(
            when: when(event),
            title: event.title,
            onTap: () => context.push('/notices/${event.id}'),
            children: [
              for (final other in event.buildings.where((b) => b != name))
                InkWell(
                  onTap: () => onOpen(other),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                    child: Text(
                      '$other에서도 열림',
                      style: TextStyle(fontWeight: AppFont.semibold, color: muted),
                    ),
                  ),
                ),
              if (_notes(event, interests).isNotEmpty) Text(_notes(event, interests).join(' · ')),
            ],
          ),
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => onOpen(null),
            style: TextButton.styleFrom(foregroundColor: muted, padding: EdgeInsets.zero),
            icon: LineIcon('M15 6l-6 6 6 6', size: 18, color: muted),
            label: const Text('오늘의 캠퍼스'),
          ),
        ),
        Text(name, style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s22)),
        if (classroomBuildings.contains(name)) _ClassroomLink(building: name),
        if (failed != null)
          _Failure(
            error: failed.error!,
            onRetry: () {
              ref.invalidate(campusProvider);
              ref.invalidate(buildingNoticesProvider(name));
            },
          ),
        if (split == null || rows == null) ...[
          if (failed == null) const _Loading(),
        ] else ...[
          ...group('지금 진행 중', split.now, eventWhen),
          ...group('다가오는 행사', split.upcoming, eventStart),
          if (rows.isNotEmpty) const _Heading('관련 공지'),
          for (final notice in rows)
            InkWell(
              onTap: () => context.push('/notices/${notice.id}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(keepWords(notice.title), style: textTheme.bodyLarge),
                    Text(notice.category.label, style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
          if (rows.isEmpty && !data!.events.any((e) => e.buildings.contains(name)))
            const _Empty('이 건물에 걸린 행사나 공지가 지금은 없어요.'),
        ],
        if (facilities.isNotEmpty) const _Heading('편의시설'),
        for (final facility in facilities)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(facility.name, style: textTheme.bodyLarge),
                Text(
                  [facility.category, facility.floor, ?facility.phone].where((text) => text.isNotEmpty).join(' · '),
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 강의실 예약으로 가는 줄. [building]이 있으면 그 건물을 고른 채로 연다. 로그인 전에 누르면 로그인부터 한다.
class _ClassroomLink extends ConsumerWidget {
  const _ClassroomLink({this.building});

  final String? building;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = Uri(
      path: '/classrooms',
      queryParameters: building == null ? null : {'building': building},
    ).toString();
    return Align(
      alignment: Alignment.centerLeft,
      child: AppLinkButton(label: '강의실 예약하기', onPressed: () => pushAfterLogin(context, ref, location)),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s20, bottom: AppSpace.s2),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(fontWeight: AppFont.semibold, color: context.colors.fgSubtle),
    ),
  );
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.when, required this.title, required this.onTap, required this.children});

  final String when;
  final String title;
  final VoidCallback onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s12,
          children: [
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(76),
              child: Text(
                when,
                style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold, color: context.colors.fgBrand),
              ),
            ),
            Expanded(
              child: DefaultTextStyle.merge(
                style: textTheme.bodyMedium,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.bodyLarge),
                    ...children,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s14),
    child: Text(message, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted)),
  );
}

class _Failure extends StatelessWidget {
  const _Failure({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s16,
    children: [
      _Empty(errorMessageOf(error)),
      AppButton(label: '다시 시도하기', onPressed: onRetry),
    ],
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Semantics(
    label: '불러오고 있어요',
    child: const Padding(
      padding: EdgeInsets.only(top: AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s12,
        children: [Skeleton(width: 96), Skeleton(height: 40), Skeleton(height: 40), Skeleton(height: 40)],
      ),
    ),
  );
}
