import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../market/presentation/widgets/form_fields.dart' show ChipField, LabeledField;
import '../../../notice/presentation/notice_labels.dart';

const clockPath = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 7.5V12l3 2';
const nextPath = 'M9 6l6 6-6 6';
const _minusPath = 'M6 12h12';
const _plusPath = 'M12 6v12M6 12h12';
const _removePath = 'M7 7l10 10M17 7L7 17';
const _checkPath = 'M5 12.5l4.5 4.5L19 7.5';

// 서버가 받는 곳의 길이와 같다
const _maxPlace = 30;

/// 누르면 고르는 창이 뜨는 칸. [text]가 null이면 아직 고르지 않았다.
class PickField extends StatelessWidget {
  const PickField({super.key, required this.label, required this.text, required this.icon, required this.onTap});

  final String label;
  final String? text;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: LabeledField(
        label: label,
        child: Material(
          color: colors.bgNeutralWeak,
          borderRadius: BorderRadius.circular(AppRadius.r3),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              FocusScope.of(context).unfocus();
              onTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                child: Row(
                  spacing: AppSpace.s8,
                  children: [
                    Expanded(
                      child: Text(
                        keepWords(text ?? '골라 주세요'),
                        style: text == null
                            ? textTheme.bodyLarge?.copyWith(color: colors.fgSubtle, fontWeight: AppFont.regular)
                            : textTheme.titleLarge,
                      ),
                    ),
                    LineIcon(icon, size: 20, color: colors.fgMuted),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 오늘부터 [maxDays]일 뒤까지 고른다. 날짜는 서울의 것이다.
Future<DateTime?> pickDay(BuildContext context, DateTime? current, {required int maxDays}) {
  final now = seoulNow(), today = DateTime(now.year, now.month, now.day);
  final last = DateTime(now.year, now.month, now.day + maxDays);
  return showDatePicker(
    context: context,
    initialDate: current == null || current.isBefore(today) || current.isAfter(last) ? today : current,
    firstDate: today,
    lastDate: last,
    cancelText: '닫기',
    confirmText: '고르기',
    // 달력의 칸은 커지지 않아 글자를 더 키우면 날짜가 잘린다
    builder: (_, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: child!),
  );
}

/// 날짜는 오늘과 내일을 바로 고르고, 시각은 따로 고른다.
class DayTimeField extends StatelessWidget {
  const DayTimeField({
    super.key,
    required this.dayLabel,
    required this.timeLabel,
    required this.maxDays,
    required this.day,
    required this.time,
    required this.onDay,
    required this.onTime,
  });

  final String dayLabel;
  final String timeLabel;
  final int maxDays;
  final DateTime? day;
  final TimeOfDay? time;
  final ValueChanged<DateTime> onDay;
  final ValueChanged<TimeOfDay> onTime;

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: time ?? TimeOfDay(hour: (seoulNow().hour + 1) % 24, minute: 0),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (picked != null) onTime(picked);
  }

  @override
  Widget build(BuildContext context) {
    final now = seoulNow();
    final today = DateTime(now.year, now.month, now.day), tomorrow = DateTime(now.year, now.month, now.day + 1);
    final isOther = day != null && day != today && day != tomorrow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s20,
      children: [
        ChipField(
          label: dayLabel,
          // 다른 날은 달력에서 고른 뒤에 그 날짜가 된다
          options: [(today, '오늘'), (tomorrow, '내일'), (isOther ? day : null, isOther ? monthDay(day!) : '다른 날')],
          selected: day ?? DateTime(0),
          onSelect: (picked) async {
            FocusScope.of(context).unfocus();
            final next = picked == null || isOther && picked == day
                ? await pickDay(context, day, maxDays: maxDays)
                : picked;
            if (next != null) onDay(next);
          },
        ),
        PickField(
          label: timeLabel,
          text: time == null ? null : '${'${time!.hour}'.padLeft(2, '0')}:${'${time!.minute}'.padLeft(2, '0')}',
          icon: clockPath,
          onTap: () => _pickTime(context),
        ),
      ],
    );
  }
}

/// 하나씩 늘리고 줄이는 인원 한 줄. [onRemove]가 있으면 줄을 뺄 수 있다.
class CountRow extends StatelessWidget {
  const CountRow({
    super.key,
    required this.label,
    required this.name,
    required this.count,
    required this.min,
    required this.max,
    required this.onChanged,
    this.onRemove,
  });

  final String label;

  /// 화면 낭독기가 읽는 단추의 이름에 넣는다.
  final String name;
  final int count;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    Widget step(String tooltip, String path, int next) {
      final isEnabled = next >= min && next <= max;
      return IconButton(
        tooltip: tooltip,
        onPressed: isEnabled
            ? () {
                AppHaptics.select();
                onChanged(next);
              }
            : null,
        style: IconButton.styleFrom(
          backgroundColor: colors.bgNeutralWeak,
          disabledBackgroundColor: colors.bgNeutralWeak,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r3)),
        ),
        icon: LineIcon(path, size: 20, color: isEnabled ? colors.fgNeutral : colors.fgPlaceholder),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: Row(
        children: [
          Expanded(child: Text(keepWords(label), style: textTheme.bodyLarge)),
          step('$name 한 명 줄이기', _minusPath, count - 1),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 52),
            child: Semantics(
              liveRegion: true,
              child: Text('$count명', textAlign: TextAlign.center, style: textTheme.titleLarge),
            ),
          ),
          step('$name 한 명 늘리기', _plusPath, count + 1),
          if (onRemove != null)
            IconButton(
              tooltip: '$name 역할 빼기',
              onPressed: onRemove,
              icon: LineIcon(_removePath, size: 18, color: colors.fgSubtle),
            ),
        ],
      ),
    );
  }
}

/// 나란히 놓고 하나를 고르는 칸. [onTap]이 null이면 고를 수 없다.
typedef CardOption = ({String title, String hint, bool isSelected, VoidCallback? onTap});

class OptionCards extends StatelessWidget {
  const OptionCards(this.options, {super.key});

  final List<CardOption> options;

  @override
  Widget build(BuildContext context) {
    // 큰 글자에서는 글이 끊기지 않게 한 줄에 하나씩 놓는다
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 1 : 2;
    return Column(
      spacing: AppSpace.s8,
      children: [
        for (var start = 0; start < options.length; start += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s8,
              children: [
                for (var index = start; index < start + columns; index++)
                  Expanded(child: index < options.length ? _card(context, options[index]) : const SizedBox()),
              ],
            ),
          ),
      ],
    );
  }

  Widget _card(BuildContext context, CardOption option) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: option.isSelected,
        enabled: option.onTap != null,
        child: Material(
          color: option.isSelected ? colors.bgDefault : colors.bgNeutralWeak,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.r3),
            side: BorderSide(color: option.isSelected ? colors.fgNeutral : Colors.transparent, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: option.onTap == null
                ? null
                : () {
                    AppHaptics.select();
                    option.onTap!();
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    keepWords(option.title),
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: AppFont.bold,
                      color: option.onTap == null ? colors.fgSubtle : null,
                    ),
                  ),
                  Text(keepWords(option.hint), style: textTheme.bodyMedium),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 고른 줄의 끝에 붙는 동그라미.
class PickMark extends StatelessWidget {
  const PickMark({super.key, required this.isPicked, this.isEnabled = true});

  final bool isPicked;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.fast),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isPicked ? colors.fgBrand : (isEnabled ? null : colors.bgNeutralWeak),
        border: isPicked ? null : Border.all(color: isEnabled ? colors.fgSubtle : colors.strokeWeak, width: 1.5),
      ),
      child: isPicked ? const Center(child: LineIcon(_checkPath, size: 16, color: AppColors.onSolid)) : null,
    );
  }
}

/// 자주 가는 곳을 고르는 창. [canType]이면 목록에 없는 곳을 직접 적을 수 있다. 닫으면 null이다.
Future<String?> showPlaceSheet(
  BuildContext context, {
  required String title,
  required List<String> places,
  String selected = '',
  String? hint,
  bool canType = false,
}) => showAppBottomSheet<String>(
  context,
  builder: (_) => _PlaceSheet(title: title, places: places, selected: selected, hint: hint, canType: canType),
);

class _PlaceSheet extends StatefulWidget {
  const _PlaceSheet({
    required this.title,
    required this.places,
    required this.selected,
    required this.hint,
    required this.canType,
  });

  final String title;
  final List<String> places;
  final String selected;
  final String? hint;
  final bool canType;

  @override
  State<_PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<_PlaceSheet> {
  late final _typed = TextEditingController(text: widget.places.contains(widget.selected) ? '' : widget.selected);

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _pick(String place) {
    AppHaptics.select();
    Navigator.pop(context, place);
  }

  void _pickTyped() {
    final typed = _typed.text.trim();
    if (typed.isNotEmpty) _pick(typed);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(keepWords(widget.title), style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
          ),
          const SizedBox(height: AppSpace.s8),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final place in widget.places)
                    MergeSemantics(
                      child: Semantics(
                        button: true,
                        selected: place == widget.selected,
                        child: InkWell(
                          onTap: () => _pick(place),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: Row(
                              children: [
                                Expanded(child: Text(keepWords(place), style: textTheme.bodyLarge)),
                                if (place == widget.selected) const PickMark(isPicked: true),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (widget.canType) ...[
            const SizedBox(height: AppSpace.s12),
            AppTextField(
              label: '여기에 없으면 직접 적어 주세요',
              hint: widget.hint,
              controller: _typed,
              maxLength: _maxPlace,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _pickTyped(),
            ),
          ],
          const SizedBox(height: AppSpace.s16),
          ListenableBuilder(
            listenable: _typed,
            builder: (context, _) => widget.canType && _typed.text.trim().isNotEmpty
                ? AppButton(label: '적은 곳으로 정하기', onPressed: _pickTyped)
                : AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context)),
          ),
        ],
      ),
    );
  }
}
