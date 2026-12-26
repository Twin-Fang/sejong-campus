import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../club/presentation/widgets/club_fields.dart' show ClubFieldError;
import '../../../market/presentation/widgets/form_fields.dart' show ChipField, LabeledField;
import '../../../notice/presentation/notice_labels.dart';
import '../../../official/presentation/widgets/official_logo.dart';
import '../../domain/entities/shop.dart';
import '../../shop_providers.dart';
import '../providers/shop_data_providers.dart';
import 'shop_fields.dart';
import 'shop_find.dart';
import 'shop_parts.dart';

const _downPath = 'm6 9 6 6 6-6';

const emptyDeal = DealDraft._(
  shop: null,
  name: '',
  areaId: null,
  photo: null,
  benefit: '',
  terms: '',
  isDated: false,
  endsOn: null,
);

/// 적고 있는 제휴 하나. [shop]이 null이면 학교 주변 매장이 아닌 제휴라 [name]을 적는다.
class DealDraft {
  const DealDraft._({
    required this.shop,
    required this.name,
    required this.areaId,
    required this.photo,
    required this.benefit,
    required this.terms,
    required this.isDated,
    required this.endsOn,
  });

  /// 올린 제휴를 고칠 때. 끝난 제휴를 다시 시작하면 지난 날을 비운다.
  factory DealDraft.of(ShopDeal deal) => DealDraft._(
    shop: switch (deal.shop) {
      final shop? => (
        key: (placeId: shop.placeId, query: shop.query),
        kind: shop.kind,
        areaId: shop.areaId,
        isFixed: true,
      ),
      null => null,
    },
    name: deal.shop == null ? deal.name : '',
    areaId: deal.shop?.areaId,
    photo: deal.photo,
    benefit: deal.benefit,
    terms: deal.terms,
    isDated: deal.endsOn != null,
    endsOn: deal.isEnded ? null : deal.endsOn,
  );

  final PickedShop? shop;
  final String name;
  final String? areaId;
  final ShopPhoto? photo;
  final String benefit;
  final String terms;

  /// 끝나는 날을 정했는지. 정했으면 [endsOn]을 골라야 한다.
  final bool isDated;
  final DateTime? endsOn;

  bool get isReady =>
      (shop == null ? name.trim().isNotEmpty : shop!.kind != null) &&
      benefit.trim().isNotEmpty &&
      (!isDated || endsOn != null && !isPast);

  bool get isPast {
    final now = seoulNow();
    return endsOn?.isBefore(DateTime(now.year, now.month, now.day)) ?? false;
  }

  DealDraft withShop(PickedShop? shop, {required String? areaId}) => _copy(shop: () => shop, areaId: () => areaId);

  /// 다음 매장도 같을 때가 많은 구역과 기간을 옮긴다.
  DealDraft withSame(DealDraft other) =>
      _copy(areaId: () => other.areaId, isDated: other.isDated, endsOn: () => other.endsOn);

  // null로 바꿀 수 있는 값은 함수로 받는다
  DealDraft _copy({
    PickedShop? Function()? shop,
    String? name,
    String? Function()? areaId,
    ShopPhoto? Function()? photo,
    String? benefit,
    String? terms,
    bool? isDated,
    DateTime? Function()? endsOn,
  }) => DealDraft._(
    shop: shop == null ? this.shop : shop(),
    name: name ?? this.name,
    areaId: areaId == null ? this.areaId : areaId(),
    photo: photo == null ? this.photo : photo(),
    benefit: benefit ?? this.benefit,
    terms: terms ?? this.terms,
    isDated: isDated ?? this.isDated,
    endsOn: endsOn == null ? this.endsOn : endsOn(),
  );

  ShopDealDraft toRequest() => (
    place: shop,
    name: shop == null ? name.trim() : null,
    areaId: areaId,
    benefit: benefit.trim(),
    terms: terms.trim(),
    endsOn: isDated ? endsOn?.toIso8601String().substring(0, 10) : null,
    photoId: photo?.id,
  );
}

/// 제휴한 곳의 이름. 매장이면 카카오맵에서 불러와 화면에만 보인다.
class DealName extends StatelessWidget {
  const DealName(this.deal, {super.key, required this.style});

  final DealDraft deal;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => switch (deal.shop) {
    final shop? => PickedPlace(shop.key, builder: (_, place, _) => Text(place?.name ?? shop.key.query, style: style)),
    null => Text(deal.name.trim(), style: style),
  };
}

/// 어느 단체의 이름으로 올리는지.
class PostingAs extends StatelessWidget {
  const PostingAs({super.key, required this.name, required this.logoUrl});

  final String name;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s14),
        decoration: BoxDecoration(color: context.colors.bgBrandWeak, borderRadius: BorderRadius.circular(AppRadius.r4)),
        child: Row(
          spacing: AppSpace.s12,
          children: [
            OfficialLogo(name: name, url: logoUrl, size: 40),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(keepWords('공식 계정으로 올려요'), style: textTheme.bodyMedium),
                  Text(name, style: textTheme.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 제휴 하나를 적는 칸들.
class DealFields extends ConsumerStatefulWidget {
  const DealFields({super.key, required this.draft, required this.onChanged, required this.onBusy, this.onRepick});

  final DealDraft draft;
  final ValueChanged<DealDraft> onChanged;
  final ValueChanged<bool> onBusy;

  /// 고칠 때는 매장을 바꿀 수 없어 null이다.
  final VoidCallback? onRepick;

  @override
  ConsumerState<DealFields> createState() => _DealFieldsState();
}

class _DealFieldsState extends ConsumerState<DealFields> {
  late final _name = TextEditingController(text: widget.draft.name);
  late final _benefit = TextEditingController(text: widget.draft.benefit);
  late final _terms = TextEditingController(text: widget.draft.terms);

  DealDraft get _draft => widget.draft;

  @override
  void dispose() {
    _name.dispose();
    _benefit.dispose();
    _terms.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = seoulNow(), today = DateTime(now.year, now.month, now.day);
    final current = _draft.endsOn;
    final day = await showDatePicker(
      context: context,
      initialDate: current == null || current.isBefore(today) ? today : current,
      firstDate: today,
      lastDate: DateTime(now.year + 5, now.month, now.day),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (day != null && mounted) widget.onChanged(_draft._copy(endsOn: () => day));
  }

  @override
  Widget build(BuildContext context) {
    final shop = _draft.shop;
    final areas = ref.watch(shopAreasProvider).value ?? const <ShopArea>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s20,
      children: [
        Semantics(header: true, child: Text(keepWords('어떤 제휴예요?'), style: Theme.of(context).textTheme.headlineMedium)),
        if (shop == null)
          AppTextField(
            label: '제휴한 곳',
            hint: '예: 확인극장',
            controller: _name,
            maxLength: 60,
            onChanged: (text) => widget.onChanged(_draft._copy(name: text)),
          )
        else ...[
          PickedPlaceBox(shop.key, onRepick: widget.onRepick),
          if (!shop.isFixed)
            KindField(
              selected: shop.kind,
              onSelect: (kind) => widget.onChanged(
                _draft._copy(shop: () => (key: shop.key, kind: kind, areaId: shop.areaId, isFixed: shop.isFixed)),
              ),
            ),
          AreaField(
            areas: areas,
            selected: _draft.areaId,
            onSelect: (id) => widget.onChanged(_draft._copy(areaId: () => id)),
          ),
        ],
        ShopPhotoField(
          photos: [?_draft.photo],
          max: 1,
          upload: ref.read(shopRepositoryProvider).uploadDealPhoto,
          onChanged: (photos) => widget.onChanged(_draft._copy(photo: () => photos.firstOrNull)),
          onBusy: widget.onBusy,
        ),
        AppTextField(
          label: '제휴 내용',
          hint: '예: 모든 메뉴 10% 할인',
          controller: _benefit,
          maxLength: 40,
          onChanged: (text) => widget.onChanged(_draft._copy(benefit: text)),
        ),
        AppTextField(
          label: '조건 (안 적어도 돼요)',
          hint: '예: 19시까지 주문하면 10%',
          controller: _terms,
          maxLength: 100,
          onChanged: (text) => widget.onChanged(_draft._copy(terms: text)),
        ),
        ChipField(
          label: '기간',
          options: const [(false, '따로 없어요'), (true, '날짜 정하기')],
          selected: _draft.isDated,
          onSelect: (dated) => widget.onChanged(_draft._copy(isDated: dated)),
        ),
        if (_draft.isDated) ...[
          _DayField(day: _draft.endsOn, onTap: _pickDay),
          if (_draft.isPast)
            const ClubFieldError('오늘이나 그 뒤의 날을 골라 주세요.')
          else
            const ShopHint('끝나기 7일 전에 운영자에게 알려요. 날이 지나면 끝난 제휴로 옮겨요.'),
        ],
      ],
    );
  }
}

/// 누르면 달력이 뜨는 칸.
class _DayField extends StatelessWidget {
  const _DayField({required this.day, required this.onTap});

  final DateTime? day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final day = this.day;
    return MergeSemantics(
      child: LabeledField(
        label: '언제까지예요?',
        child: Material(
          color: context.colors.bgNeutralWeak,
          borderRadius: BorderRadius.circular(AppRadius.r3),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      keepWords(day == null ? '골라 주세요' : pastDateLabel(day)),
                      style: day == null
                          ? textTheme.bodyLarge?.copyWith(color: context.colors.fgSubtle)
                          : textTheme.titleLarge,
                    ),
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
