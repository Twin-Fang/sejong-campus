import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../feed/presentation/photo_tools.dart';
import '../../../market/presentation/widgets/form_fields.dart' show ChipField, LabeledField;
import '../../domain/entities/shop.dart';
import '../shop_labels.dart';
import 'shop_parts.dart';

const _removePath = 'M7 7l10 10M17 7L7 17';
const _plusPath = 'M12 5v14M5 12h14';
const _tile = 104.0;

/// 가게의 종류. 카카오의 분류로 미리 고르지 않고 학생이 고른다.
class KindField extends StatelessWidget {
  const KindField({super.key, required this.selected, required this.onSelect});

  final ShopKind? selected;
  final ValueChanged<ShopKind> onSelect;

  @override
  Widget build(BuildContext context) => ChipField(
    label: '종류',
    options: [for (final kind in ShopKind.values) (kind, kind.label)],
    selected: selected,
    onSelect: onSelect,
  );
}

/// 구역. 다시 누르면 풀린다.
class AreaField extends StatelessWidget {
  const AreaField({super.key, required this.areas, required this.selected, required this.onSelect});

  final List<ShopArea> areas;
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) => areas.isEmpty
      ? const SizedBox.shrink()
      : ChipField(
          label: '구역 (모르면 고르지 않아도 돼요)',
          options: [for (final area in areas) (area.id, area.name)],
          selected: selected,
          onSelect: (id) => onSelect(id == selected ? null : id),
        );
}

/// 여러 개를 고르는 칩.
class MoodField extends StatelessWidget {
  const MoodField({super.key, required this.selected, required this.onChanged});

  final List<ShopMood> selected;
  final ValueChanged<List<ShopMood>> onChanged;

  @override
  Widget build(BuildContext context) => LabeledField(
    label: '어떤 때 좋아요? (안 골라도 돼요)',
    child: Wrap(
      spacing: AppSpace.s8,
      runSpacing: AppSpace.s8,
      children: [
        for (final mood in ShopMood.values)
          AppChip(
            label: mood.label,
            selected: selected.contains(mood),
            onTap: () =>
                onChanged(selected.contains(mood) ? [...selected.where((it) => it != mood)] : [...selected, mood]),
          ),
      ],
    ),
  );
}

/// 사진을 고르는 대로 올린다.
class ShopPhotoField extends StatefulWidget {
  const ShopPhotoField({
    super.key,
    required this.photos,
    required this.max,
    required this.upload,
    required this.onChanged,
    required this.onBusy,
  });

  final List<ShopPhoto> photos;
  final int max;
  final Future<ShopPhoto> Function(Uint8List bytes) upload;
  final ValueChanged<List<ShopPhoto>> onChanged;
  final ValueChanged<bool> onBusy;

  @override
  State<ShopPhotoField> createState() => _ShopPhotoFieldState();
}

class _ShopPhotoFieldState extends State<ShopPhotoField> {
  bool _busy = false;

  void _setBusy(bool busy) {
    setState(() => _busy = busy);
    widget.onBusy(busy);
  }

  Future<void> _pick() async {
    _setBusy(true);
    final picked = await pickPhotoDrafts(context, max: widget.max - widget.photos.length);
    for (final photo in picked) {
      if (!mounted) return;
      ShopPhoto? added;
      await attempt(context, () async => added = await widget.upload(await renderPhoto(photo, null)));
      if (!mounted) return;
      if (added == null) break;
      widget.onChanged([...widget.photos, added!]);
    }
    if (mounted) _setBusy(false);
  }

  @override
  Widget build(BuildContext context) => LabeledField(
    label: '사진 (안 넣어도 돼요)',
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        spacing: AppSpace.s10,
        children: [
          for (final (index, photo) in widget.photos.indexed) _photo(photo, index + 1),
          if (widget.photos.length < widget.max) _add(),
        ],
      ),
    ),
  );

  Widget _photo(ShopPhoto photo, int number) => SizedBox.square(
    dimension: _tile,
    child: Stack(
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.r3),
            child: ShopPhotoImage(photo, label: '$number번째 사진'),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: IconButton(
            tooltip: '$number번째 사진 빼기',
            onPressed: _busy ? null : () => widget.onChanged([...widget.photos.where((it) => it.id != photo.id)]),
            icon: Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
              child: const LineIcon(_removePath, size: 14, color: AppColors.onSolid),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _add() => Material(
    color: context.colors.bgNeutralWeak,
    borderRadius: BorderRadius.circular(AppRadius.r3),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: _busy ? null : _pick,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: _tile, minHeight: _tile),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpace.s4,
            children: [
              const LineIcon(_plusPath),
              Text(
                _busy
                    ? '올리고 있어요'
                    : widget.max > 1
                    ? '사진 고르기 ${widget.photos.length}/${widget.max}'
                    : '사진 고르기',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
