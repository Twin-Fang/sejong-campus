import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_svg.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../menu/domain/entities/app_feature.dart';
import '../../../menu/presentation/widgets/shortcut_section.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/widgets/category_icon.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../domain/entities/home_layout.dart';
import '../providers/home_data_providers.dart';
import '../widgets/pick_sheet.dart';

const _gripPath = 'M5 9h14M5 15h14';

String _iconOf(HomeTopic topic) => switch (topic) {
  HomeTopic.forYou => NoticeCategory.extracurricular.iconPath,
  HomeTopic.open => NoticeCategory.general.iconPath,
  HomeTopic.department => NoticeCategory.academic.iconPath,
  HomeTopic.freshman => NoticeCategory.startup.iconPath,
  HomeTopic.labs => NoticeCategory.research.iconPath,
  HomeTopic.contest => NoticeCategory.contest.iconPath,
  HomeTopic.activity => NoticeCategory.activity.iconPath,
  _ => topic.category!.iconPath,
};

/// 홈 꾸미기: 내 소식의 주제, 구역의 순서와 숨기기, 바로가기. 나갈 때 바꾼 것을 저장한다.
class HomeEditPage extends ConsumerStatefulWidget {
  const HomeEditPage({super.key});

  @override
  ConsumerState<HomeEditPage> createState() => _HomeEditPageState();
}

class _HomeEditPageState extends ConsumerState<HomeEditPage> {
  /// 바꾼 구성. 아직 바꾸지 않았으면 null이다.
  HomeLayout? _draft;
  bool _saving = false;
  bool _failed = false;

  void _change(HomeLayout layout) => setState(() {
    _draft = layout;
    _failed = false;
  });

  Future<void> _leave() async {
    if (_saving) return;
    final draft = _draft;
    // 저장하지 못했다고 알린 뒤에 다시 나가면 그대로 보낸다
    if (draft != null && !_failed) {
      setState(() => _saving = true);
      try {
        await ref.read(meProvider.notifier).save((repository) => repository.saveHomeLayout(draft));
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _failed = true;
        });
        showErrorNotice(context, '홈을 저장하지 못했어요. ${errorMessageOf(error)}');
        return;
      }
      if (!mounted) return;
    }
    context.canPop() ? context.pop() : context.go('/');
  }

  Future<void> _pickTopics(HomeLayout layout) async {
    final topics = await showAppBottomSheet<List<HomeTopic>>(
      context,
      builder: (_) => PickSheet(
        title: '어떤 소식을 볼까요?',
        groups: topicGroups,
        labelOf: (topic) => topic.label,
        selected: layout.topics,
        max: maxTopics,
      ),
    );
    if (topics != null && mounted) _change(layout.copyWith(topics: topics));
  }

  Future<void> _pickShortcuts(HomeLayout layout) async {
    final shortcuts = await showAppBottomSheet<List<AppFeature>>(
      context,
      builder: (_) => PickSheet(
        title: '어떤 기능을 바로 열까요?',
        groups: menuGroups,
        labelOf: (feature) => feature.label,
        selected: layout.shortcuts,
        max: maxShortcuts,
      ),
    );
    if (shortcuts != null && mounted) _change(layout.copyWith(shortcuts: shortcuts));
  }

  Future<void> _reset() async {
    final stage = await showAppBottomSheet<HomeStage>(context, builder: (_) => const _StageSheet());
    if (stage == null || !mounted) return;
    _change(HomeLayout.recommended(stage, ref.read(meProvider).value?.interests ?? const []));
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(meProvider);
    final layout = _draft ?? ref.watch(homeLayoutProvider);
    return BackScaffold(
      title: '홈 꾸미기',
      onBack: _leave,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppSpace.s20),
          child: AppLinkButton(label: _saving ? '저장하고 있어요' : '완료', onPressed: _saving ? null : _leave),
        ),
      ],
      // 내 정보를 못 받은 채로 저장하면 전에 꾸민 것을 덮는다
      body: student.hasError && !student.hasValue
          ? MessageView.error(student.error!, title: '내 홈을 불러오지 못했어요', onRetry: () => ref.invalidate(meProvider))
          : layout == null
          ? const SizedBox.shrink()
          : _body(layout),
    );
  }

  Widget _body(HomeLayout layout) => CustomScrollView(
    slivers: [
      const SliverToBoxAdapter(child: SettingsHeading('내 소식에서 볼 주제', divided: false)),
      _Reorderable(
        items: layout.topics,
        onMove: (topics) => _change(layout.copyWith(topics: topics)),
        rowOf: (topic, grip) => _Row(leading: LineIcon(_iconOf(topic)), label: topic.label, grip: grip),
      ),
      SliverToBoxAdapter(
        child: AppRow(label: '주제 고르기', value: '${layout.topics.length}개', onTap: () => _pickTopics(layout)),
      ),
      const SliverToBoxAdapter(child: SettingsHeading('홈에서 보이는 순서')),
      _Reorderable(
        items: layout.areas,
        onMove: (areas) => _change(layout.copyWith(areas: areas)),
        rowOf: (area, grip) => _Row(
          leading: AppSvg(area.icon, height: AppSpace.s24),
          label: area.label,
          grip: grip,
          isShown: !layout.hidden.contains(area),
          onShow: (shown) => _change(
            layout.copyWith(
              hidden: {
                for (final hidden in layout.hidden)
                  if (hidden != area) hidden,
                if (!shown) area,
              },
            ),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SettingsHeading('바로가기'),
            // 여기에서는 모양만 보인다
            IgnorePointer(child: ShortcutRow(features: layout.shortcuts)),
            AppRow(label: '바로가기 고르기', value: '${layout.shortcuts.length}개', onTap: () => _pickShortcuts(layout)),
            Padding(
              padding: const EdgeInsets.all(AppSpace.s20),
              child: AppButton(label: '추천 구성으로 되돌리기', neutral: true, onPressed: _reset),
            ),
          ],
        ),
      ),
    ],
  );
}

/// 끌어서 순서를 바꾸는 목록.
class _Reorderable<T extends Enum> extends StatelessWidget {
  const _Reorderable({required this.items, required this.onMove, required this.rowOf});

  final List<T> items;
  final ValueChanged<List<T>> onMove;
  final Widget Function(T item, Widget grip) rowOf;

  @override
  Widget build(BuildContext context) => SliverReorderableList(
    itemCount: items.length,
    onReorderStart: (_) => AppHaptics.select(),
    onReorderItem: (from, to) {
      final rest = [
        for (final item in items)
          if (item != items[from]) item,
      ];
      onMove([...rest.take(to), items[from], ...rest.skip(to)]);
    },
    proxyDecorator: (child, _, _) => Material(color: context.colors.bgFloating, elevation: 4, child: child),
    itemBuilder: (context, index) => Material(
      key: ValueKey(items[index]),
      color: Colors.transparent,
      child: rowOf(
        items[index],
        ReorderableDragStartListener(
          index: index,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
            child: LineIcon(_gripPath, color: context.colors.fgSubtle),
          ),
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.leading, required this.label, required this.grip, this.isShown, this.onShow});

  final Widget leading;
  final String label;
  final Widget grip;

  /// 숨길 수 있는 줄에만 있다.
  final bool? isShown;
  final ValueChanged<bool>? onShow;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox(width: AppSpace.s20),
      leading,
      Expanded(
        child: isShown == null
            ? AppRow(
                label: label,
                padding: const EdgeInsets.only(left: AppSpace.s12),
              )
            : AppSwitchRow(
                label: label,
                value: isShown!,
                onChanged: onShow,
                padding: const EdgeInsets.only(left: AppSpace.s12),
              ),
      ),
      grip,
    ],
  );
}

/// 어떤 학생에게 맞춘 구성으로 되돌릴지 고르는 판.
class _StageSheet extends StatelessWidget {
  const _StageSheet();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
          child: Text('어떤 구성으로 시작할까요?', style: Theme.of(context).textTheme.titleLarge),
        ),
        for (final stage in HomeStage.values)
          AppRow(
            label: stage.label,
            description: stage.topics.map((topic) => topic.label).join(', '),
            onTap: () => Navigator.pop(context, stage),
          ),
        const SizedBox(height: AppSpace.s20),
      ],
    ),
  );
}
