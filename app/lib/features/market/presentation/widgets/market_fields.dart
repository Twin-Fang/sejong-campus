import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../market_look.dart';
import 'market_parts.dart';

const _downPath = 'm6 9 6 6 6-6';
const _minusPath = 'M6 12h12';
const _plusPath = 'M12 6v12M6 12h12';

// 서버가 받는 인원과 같다. 글쓴이도 센다
const _minPeople = 2;
const _maxPeople = 100;

/// 이름표가 위에 붙은 자리.
class FormLabel extends StatelessWidget {
  const FormLabel({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: MarketText.label),
      const SizedBox(height: MarketSize.labelGap),
      child,
    ],
  );
}

/// 테두리가 있는 글 칸. [label]이 없으면 칸만 그린다.
class FormTextField extends StatelessWidget {
  const FormTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.maxLength,
    this.minLines,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
    this.prefix,
    this.isEnabled = true,
    this.onChanged,
  });

  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final int? maxLength;
  final int? minLines;
  final int? maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  /// 칸 앞에 늘 보이는 글자("₩").
  final String? prefix;
  final bool isEnabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
      gapPadding: 0,
      borderRadius: BorderRadius.circular(MarketSize.fieldRadius),
      borderSide: BorderSide(color: color, width: width),
    );
    final field = TextField(
      controller: controller,
      enabled: isEnabled,
      autocorrect: false,
      maxLength: maxLength,
      minLines: minLines,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      style: MarketText.field,
      decoration: InputDecoration(
        isDense: true,
        counterText: '',
        hintText: hint == null ? null : keepWords(hint!),
        hintMaxLines: maxLines,
        hintStyle: MarketText.hint,
        filled: true,
        fillColor: isEnabled ? colors.bgDefault : colors.bgNeutralWeak,
        contentPadding: const EdgeInsets.all(MarketSize.fieldPad),
        prefixIconConstraints: const BoxConstraints(),
        prefixIcon: prefix == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: MarketSize.fieldPad, right: AppSpace.s6),
                child: Text(prefix!, style: MarketText.hint),
              ),
        enabledBorder: border(colors.strokeWeak),
        disabledBorder: border(colors.strokeWeak),
        focusedBorder: border(colors.fgNeutral, 2),
      ),
    );
    final label = this.label;
    // 화면 낭독기가 이름표를 입력 칸의 이름으로 읽게 묶는다
    return label == null
        ? field
        : MergeSemantics(
            child: FormLabel(label: label, child: field),
          );
  }
}

/// 여럿 가운데 하나를 고르는 칩들.
class FormChips<T> extends StatelessWidget {
  const FormChips({super.key, required this.options, required this.selected, required this.onSelect});

  final List<(T, String)> options;
  final T? selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: MarketSize.chipGap,
    runSpacing: AppSpace.s2,
    children: [
      for (final (value, text) in options)
        MarketChip(
          label: text,
          selected: value == selected,
          height: MarketSize.formChip,
          outlined: true,
          onTap: () => onSelect(value),
        ),
    ],
  );
}

/// 칸과 같은 모양의 상자.
class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: MarketSize.button),
    decoration: BoxDecoration(
      border: Border.all(color: context.colors.strokeWeak),
      borderRadius: BorderRadius.circular(MarketSize.fieldRadius),
    ),
    child: child,
  );
}

/// 누르면 달력과 시계가 차례로 뜨는 칸.
class FormWhen extends StatelessWidget {
  const FormWhen({super.key, required this.label, required this.at, required this.onChanged});

  final String label;
  final DateTime? at;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final now = seoulNow(), today = DateTime(now.year, now.month, now.day);
    final current = at == null ? null : seoulTime(at!);
    final day = await showDatePicker(
      context: context,
      initialDate: current == null || current.isBefore(today) ? today : current,
      firstDate: today,
      lastDate: DateTime(now.year + 1, now.month, now.day - 1),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current ?? DateTime(now.year, now.month, now.day, now.hour + 1)),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (time == null || !context.mounted) return;
    // 고른 것은 서울 시각이다
    onChanged(DateTime.utc(day.year, day.month, day.day, time.hour, time.minute).subtract(const Duration(hours: 9)));
  }

  @override
  Widget build(BuildContext context) {
    final at = this.at;
    return MergeSemantics(
      child: FormLabel(
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(MarketSize.fieldRadius),
          onTap: () => _pick(context),
          child: _Box(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: MarketSize.fieldPad, vertical: AppSpace.s12),
              child: Row(
                children: [
                  Expanded(
                    child: at == null
                        ? Text('골라 주세요', style: MarketText.hint)
                        : Text(whenText(at), style: MarketText.field),
                  ),
                  LineIcon(_downPath, size: 20, color: context.colors.fgSubtle),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 나를 포함한 인원을 하나씩 늘리고 줄인다. 이미 모인 인원([least])보다 줄일 수 없다.
class FormPeople extends StatelessWidget {
  const FormPeople({super.key, required this.label, required this.count, required this.least, required this.onChanged});

  final String label;
  final int count;
  final int least;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final low = least > _minPeople ? least : _minPeople;
    Widget step(String tooltip, String path, int next) {
      final isEnabled = next >= low && next <= _maxPeople;
      return IconButton(
        tooltip: tooltip,
        onPressed: isEnabled
            ? () {
                AppHaptics.select();
                onChanged(next);
              }
            : null,
        icon: LineIcon(path, size: 20, color: isEnabled ? null : context.colors.fgPlaceholder),
      );
    }

    return FormLabel(
      label: label,
      child: _Box(
        child: Row(
          children: [
            step('한 명 줄이기', _minusPath, count - 1),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text('$count명', textAlign: TextAlign.center, style: MarketText.price),
              ),
            ),
            step('한 명 늘리기', _plusPath, count + 1),
          ],
        ),
      ),
    );
  }
}
