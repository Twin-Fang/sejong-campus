import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/game.dart';
import '../../domain/game_rules.dart';
import '../game_labels.dart';
import 'game_parts.dart';

/// 룰렛의 항목 한 줄에 이름과 숫자를 나란히 놓을 수 있는 폭.
const _rowWidth = 340.0;

/// 룰렛의 항목과 나올 확률.
class WheelEditor extends StatefulWidget {
  const WheelEditor({super.key, required this.items, required this.onChanged});

  final List<WheelItem> items;
  final ValueChanged<List<WheelItem>> onChanged;

  @override
  State<WheelEditor> createState() => _WheelEditorState();
}

class _WheelEditorState extends State<WheelEditor> {
  /// 가운데 줄을 지워도 다른 줄의 적던 칸이 섞이지 않게 줄마다 갖는 값.
  late final _keys = [for (final _ in widget.items) UniqueKey()];

  void _put(int at, WheelItem item) =>
      widget.onChanged([for (final (i, it) in widget.items.indexed) i == at ? item : it]);

  void _remove(int at) {
    _keys.removeAt(at);
    widget.onChanged([...widget.items]..removeAt(at));
  }

  void _add() {
    _keys.add(UniqueKey());
    widget.onChanged([...widget.items, (name: '', weight: 1)]);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items, total = items.fold(0, (sum, it) => sum + it.weight);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s10,
      children: [
        const GameHint('숫자가 클수록 자주 나와요.'),
        for (final (i, item) in items.indexed)
          _WheelRow(
            key: _keys[i],
            index: i,
            item: item,
            percent: (item.weight / total * 100).round(),
            onChanged: (item) => _put(i, item),
            onRemove: items.length > minChoices ? () => _remove(i) : null,
          ),
        if (items.length < maxItems) AppButton(label: '항목 더하기', neutral: true, onPressed: _add),
        GameHint.money([for (final item in items) item.name]),
      ],
    );
  }
}

class _WheelRow extends StatelessWidget {
  const _WheelRow({
    super.key,
    required this.index,
    required this.item,
    required this.percent,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final WheelItem item;
  final int percent;
  final ValueChanged<WheelItem> onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = item.name.trim().isEmpty ? '${index + 1}번째 항목' : item.name.trim();
    void weigh(int weight) => onChanged((name: item.name, weight: weight));
    final field = _EditField(
      label: '${index + 1}번째 항목',
      hint: '항목',
      text: item.name,
      maxLength: itemLength,
      onChanged: (name) => onChanged((name: name, weight: item.weight)),
    );
    final steps = [
      _StepButton(
        icon: minusPath,
        label: '$name 덜 나오게',
        onPressed: item.weight > 1 ? () => weigh(item.weight - 1) : null,
      ),
      SizedBox(
        width: 28,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Text('${item.weight}', textAlign: TextAlign.center, style: textTheme.labelLarge),
        ),
      ),
      _StepButton(
        icon: plusPath,
        label: '$name 더 나오게',
        onPressed: item.weight < maxWeight ? () => weigh(item.weight + 1) : null,
      ),
    ];
    final percentText = Text('$percent%', textAlign: TextAlign.end, style: textTheme.bodyMedium);
    final remove = _RemoveButton(label: '$name 지우기', onPressed: onRemove);
    return LayoutBuilder(
      builder: (context, constraints) {
        // 큰 글자나 좁은 화면에서는 적는 칸이 좁아져 숫자를 아래로 내린다
        if (constraints.maxWidth < _rowWidth || MediaQuery.textScalerOf(context).scale(1) > 1.3) {
          return Column(
            spacing: AppSpace.s6,
            children: [
              Row(
                children: [
                  Expanded(child: field),
                  remove,
                ],
              ),
              Row(
                spacing: AppSpace.s4,
                children: [
                  ...steps,
                  Expanded(child: percentText),
                ],
              ),
            ],
          );
        }
        return Row(
          spacing: AppSpace.s4,
          children: [
            Expanded(child: field),
            const SizedBox(width: AppSpace.s2),
            ...steps,
            SizedBox(width: 44, child: percentText),
            remove,
          ],
        );
      },
    );
  }
}

/// 사다리의 사람과 결과. [names]가 null이면 사람은 방에 있는 학생이라 결과만 적는다.
class LadderEditor extends StatefulWidget {
  const LadderEditor({super.key, this.names, required this.outcomes, required this.onChanged});

  final List<String>? names;
  final List<String> outcomes;
  final void Function(List<String> names, List<String> outcomes) onChanged;

  @override
  State<LadderEditor> createState() => _LadderEditorState();
}

class _LadderEditorState extends State<LadderEditor> {
  late final _keys = [for (final _ in widget.outcomes) UniqueKey()];

  static List<String> _put(List<String> list, int at, String value) => [
    for (final (i, it) in list.indexed) i == at ? value : it,
  ];

  void _remove(int at) {
    _keys.removeAt(at);
    widget.onChanged([...widget.names!]..removeAt(at), [...widget.outcomes]..removeAt(at));
  }

  void _add() {
    _keys.add(UniqueKey());
    widget.onChanged([...widget.names!, ''], [...widget.outcomes, pass]);
  }

  @override
  Widget build(BuildContext context) {
    final LadderEditor(:names, :outcomes, :onChanged) = widget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s10,
      children: [
        GameHint(names == null ? '사람은 방에 들어온 학생이 저절로 들어가요. 결과는 섞여서 놓여요.' : '사람과 결과를 짝지어 적지 않아도 돼요. 결과는 섞여서 놓여요.'),
        for (final (i, outcome) in outcomes.indexed)
          Row(
            key: _keys[i],
            spacing: AppSpace.s8,
            children: [
              if (names != null)
                Expanded(
                  child: _EditField(
                    label: '${i + 1}번째 사람',
                    hint: '이름',
                    text: names[i],
                    maxLength: nameLength,
                    onChanged: (name) => onChanged(_put(names, i, name), outcomes),
                  ),
                ),
              Expanded(
                child: _EditField(
                  label: '${i + 1}번째 결과',
                  hint: '결과',
                  text: outcome,
                  maxLength: outcomeLength,
                  onChanged: (outcome) => onChanged(names ?? const [], _put(outcomes, i, outcome)),
                ),
              ),
              if (names != null)
                _RemoveButton(
                  label: '${names[i].trim().isEmpty ? '${i + 1}번째 사람' : names[i].trim()} 지우기',
                  onPressed: outcomes.length > minChoices ? () => _remove(i) : null,
                ),
            ],
          ),
        if (names != null && names.length < maxPeople) AppButton(label: '사람 더하기', neutral: true, onPressed: _add),
        GameHint.money([...?names, ...outcomes]),
      ],
    );
  }
}

/// 한 줄의 적는 칸. 처음 글([text])만 받고 그 뒤로는 스스로 갖는다.
class _EditField extends StatefulWidget {
  const _EditField({
    required this.label,
    required this.hint,
    required this.text,
    required this.maxLength,
    required this.onChanged,
  });

  /// 화면 낭독기가 읽는 이름.
  final String label;
  final String hint;
  final String text;
  final int maxLength;
  final ValueChanged<String> onChanged;

  @override
  State<_EditField> createState() => _EditFieldState();
}

class _EditFieldState extends State<_EditField> {
  late final _controller = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    child: AppTextField(
      hint: widget.hint,
      controller: _controller,
      maxLength: widget.maxLength,
      textInputAction: TextInputAction.next,
      onChanged: widget.onChanged,
    ),
  );
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.label, required this.onPressed});

  final String icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        maximumSize: const Size(44, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: colors.bgNeutralWeak,
        disabledBackgroundColor: colors.bgNeutralWeak,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r3)),
      ),
      icon: LineIcon(icon, size: 18, color: onPressed == null ? colors.fgPlaceholder : null),
    );
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      minimumSize: const Size(44, 44),
      maximumSize: const Size(44, 44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: LineIcon(
      removePath,
      size: 18,
      color: onPressed == null ? context.colors.fgPlaceholder : context.colors.fgMuted,
    ),
  );
}
