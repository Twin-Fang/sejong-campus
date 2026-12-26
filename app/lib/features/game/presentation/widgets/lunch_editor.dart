import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/game.dart';
import '../../domain/game_rules.dart';
import '../../game_providers.dart';
import '../game_labels.dart';
import 'game_parts.dart';
import 'game_sheet.dart';

/// 어디에서 고를지와 어떤 종류를 뺄지. 음식을 하나씩 빼는 창은 [onChanged]를 바로 부른다.
class LunchEditor extends ConsumerWidget {
  const LunchEditor({super.key, required this.lunch, required this.onChanged, this.isInset = true});

  final LunchSetup lunch;

  /// 옆 여백을 스스로 두는지. 이미 여백이 있는 창에서는 끈다.
  final bool isInset;
  final ValueChanged<LunchSetup> onChanged;

  double get _side => isInset ? AppSpace.s20 : 0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = gameFoodsProvider(lunch.cafeteria), async = ref.watch(provider);
    final groups = async.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(_side, 0, _side, AppSpace.s16),
          child: AppLineTabs(
            options: const [(false, '음식 종류'), (true, '오늘의 교내 식당')],
            selected: lunch.cafeteria,
            onSelect: (cafeteria) =>
                onChanged((cafeteria: cafeteria, excludedCategoryIds: const [], excludedNames: const [])),
          ),
        ),
        if (groups == null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: _side),
            child: async.hasError && !async.isLoading
                ? SectionFailed(
                    '고를 음식을 불러오지 못했어요. ${errorMessageOf(async.error!)}',
                    onRetry: () => ref.invalidate(provider),
                  )
                : const _Waiting(),
          )
        else if (groups.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: _side),
            child: const GameHint('오늘은 고를 메뉴가 없어요. 음식 종류에서 골라 보세요.'),
          )
        else
          ..._groups(context, groups),
      ],
    );
  }

  List<Widget> _groups(BuildContext context, List<FoodGroup> groups) {
    final hasAny = groups.any((it) => isGroupOn(it, lunch));
    return [
      Padding(
        padding: EdgeInsets.symmetric(horizontal: _side),
        // 큰 글자에서는 버튼이 다음 줄로 내려간다
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                keepWords('${candidatesOf(groups, lunch).length}가지에서 골라요'),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            AppLinkButton(
              label: hasAny ? '모두 풀기' : '모두 고르기',
              onPressed: () => onChanged(switchGroups(groups, lunch, on: !hasAny)),
            ),
          ],
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(_side, AppSpace.s4, _side, AppSpace.s8),
        child: Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final group in groups)
              AppChip(
                label: group.name,
                selected: isGroupOn(group, lunch),
                onTap: () => onChanged(switchGroups([group], lunch, on: !isGroupOn(group, lunch))),
              ),
          ],
        ),
      ),
      GameRow(
        icon: mealPath,
        side: _side,
        label: '음식 하나씩 빼기',
        detail: _excludedText(groups),
        onTap: () => showAppBottomSheet<void>(
          context,
          builder: (_) => _FoodPicker(lunch: lunch, groups: groups, onChanged: onChanged),
        ),
      ),
    ];
  }

  /// 켜 둔 묶음에서 뺀 음식만 알린다.
  String _excludedText(List<FoodGroup> groups) {
    final shown = {
      for (final group in groups)
        if (isGroupOn(group, lunch))
          for (final food in group.foods) food.name,
    };
    final excluded = [...lunch.excludedNames.where(shown.contains)];
    return switch (excluded.length) {
      0 => '먹기 싫은 음식을 빼고 돌려요',
      1 || 2 => '${withObject(excluded.join(', '))} 뺐어요',
      final count => '${excluded.first} 외 ${count - 1}개를 뺐어요',
    };
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => Semantics(
    label: '불러오고 있어요',
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s16,
      children: [
        SkeletonLine(.4, height: 18),
        Skeleton(height: 44, radius: AppRadius.r3),
        Skeleton(height: 44, radius: AppRadius.r3),
      ],
    ),
  );
}

/// 음식을 찾아 하나씩 뺀다. 누를 때마다 바로 바뀐다.
class _FoodPicker extends StatefulWidget {
  const _FoodPicker({required this.lunch, required this.groups, required this.onChanged});

  final LunchSetup lunch;
  final List<FoodGroup> groups;
  final ValueChanged<LunchSetup> onChanged;

  @override
  State<_FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<_FoodPicker> {
  /// 고르는 동안 켜 둔 묶음은 그대로 둔다. 식당의 메뉴를 모두 빼도 되돌릴 수 있게 사라지지 않는다.
  late final _shown = [...widget.groups.where((it) => isGroupOn(it, widget.lunch))];
  late LunchSetup _lunch = widget.lunch;
  String _query = '';

  void _change(LunchSetup lunch) {
    setState(() => _lunch = lunch);
    widget.onChanged(lunch);
  }

  @override
  Widget build(BuildContext context) {
    final count = candidatesOf(widget.groups, _lunch).length, isReady = count >= minChoices;
    final found = [
      for (final group in _shown)
        (name: group.name, foods: [...group.foods.where((food) => food.name.contains(_query.trim()))]),
    ].where((it) => it.foods.isNotEmpty);
    return GameSheet(
      title: '음식 하나씩 빼기',
      footer: [
        AppButton(
          label: isReady ? '$count가지에서 고르기' : '두 가지는 남겨 주세요',
          onPressed: isReady ? () => Navigator.pop(context) : null,
        ),
      ],
      children: [
        AppTextField(
          hint: '음식 이름으로 찾기',
          maxLength: itemLength,
          textInputAction: TextInputAction.search,
          onChanged: (query) => setState(() => _query = query),
        ),
        if (_lunch.excludedNames.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(
              label: '모두 되돌리기',
              onPressed: () => _change((
                cafeteria: _lunch.cafeteria,
                excludedCategoryIds: _lunch.excludedCategoryIds,
                excludedNames: const [],
              )),
            ),
          ),
        if (found.isEmpty) ...[const SizedBox(height: AppSpace.s12), const GameHint('맞는 음식을 찾지 못했어요. 다른 이름으로 찾아보세요.')],
        for (final group in found) ...[
          const SizedBox(height: AppSpace.s16),
          Semantics(
            header: true,
            child: Text(group.name, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold)),
          ),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final food in group.foods)
                _FoodChip(
                  food.name,
                  isExcluded: _lunch.excludedNames.contains(food.name),
                  onTap: () => _change(flipFood(_lunch, food.name)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// 누르면 빠지는 음식. 뺀 것은 줄을 긋는다.
class _FoodChip extends StatelessWidget {
  const _FoodChip(this.name, {required this.isExcluded, required this.onTap});

  final String name;
  final bool isExcluded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: isExcluded,
      label: '$name 빼기',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: isExcluded ? colors.bgNeutralWeak : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r3),
          side: isExcluded ? BorderSide.none : BorderSide(color: colors.strokeWeak),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.select();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s12),
            child: Text(
              name,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: AppFont.s15,
                color: isExcluded ? colors.fgSubtle : colors.fgNeutral,
                decoration: isExcluded ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
