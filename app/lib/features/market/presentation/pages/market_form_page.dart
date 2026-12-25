import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../community/domain/entities/post.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/market_item.dart';
import '../../market_providers.dart';
import '../market_labels.dart';
import '../providers/market_data_providers.dart';
import '../widgets/bottom_dock.dart';
import '../widgets/form_fields.dart';
import '../widgets/photo_field.dart';

const _maxPrice = 100000000;
const _nextPath = 'M9 6l6 6-6 6';
const _alertPath = 'M12 4.5 20.5 19h-17ZM12 10.5v3.5M12 16.6v.1';

/// 글 올리기와 고치기. [id]를 주면 고친다.
class MarketFormPage extends StatelessWidget {
  const MarketFormPage({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: id == null ? '글 올리기' : '글 고치기',
    body: CommunityGate(
      failed: '장터를 불러오지 못했어요',
      builder: (me) => id == null ? _Form(me: me) : _Editor(id: id!, me: me),
    ),
  );
}

class _Editor extends ConsumerWidget {
  const _Editor({required this.id, required this.me});

  final String id;
  final Me me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = ref.watch(marketDetailProvider(id));
    final detail = currentOf(found);
    if (detail != null) {
      return detail.mine
          ? _Form(me: me, detail: detail)
          : const MessageView(scene: SolidScene.lost, message: '내가 올린 글만 고칠 수 있어요');
    }
    return found.hasError && !found.isLoading
        ? MessageView.error(found.error!, onRetry: () => ref.invalidate(marketDetailProvider(id)))
        : const SkeletonForm();
  }
}

/// 종류를 먼저 고르고, 그 종류에 필요한 칸만 적는다. 사진은 고르는 대로 올리고, 글을 올릴 때 붙인다.
class _Form extends ConsumerStatefulWidget {
  const _Form({required this.me, this.detail});

  final Me me;
  final MarketDetail? detail;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

typedef _Draft = ({
  String title,
  String course,
  String link,
  String price,
  String place,
  String content,
  MarketType? type,
  ItemCategory? category,
  bool brandNew,
  int capacity,
  DateTime? deadline,
  List<MarketImage> images,
  AuthorDisplay display,
});

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  late final _item = widget.detail?.item;
  late final _title = TextEditingController(text: _item?.title);
  late final _course = TextEditingController(text: _item?.course);
  late final _link = TextEditingController(text: _item?.linkUrl);
  late final _price = TextEditingController(text: _item == null ? null : commaText(_item.price));
  late final _place = TextEditingController(text: _item?.place);
  late final _content = TextEditingController(text: widget.detail?.content);
  late MarketType? _type = _item?.type;
  late ItemCategory? _category = _item?.category;
  late bool _brandNew = _item?.brandNew ?? false;
  late int _capacity = _item?.capacity ?? 4;
  late DateTime? _deadline = _item?.deadline;
  late List<MarketImage> _images = widget.detail?.images ?? const [];
  final _priceErrorKey = GlobalKey();
  var _display = AuthorDisplay.partial;
  var _uploading = false;
  var _sending = false;

  @override
  String get draftName => '장터 ${_item?.id}';

  @override
  _Draft get draft => (
    title: _title.text,
    course: _course.text,
    link: _link.text,
    price: _price.text,
    place: _place.text,
    content: _content.text,
    type: _type,
    category: _category,
    brandNew: _brandNew,
    capacity: _capacity,
    deadline: _deadline,
    images: _images,
    display: _display,
  );

  @override
  set draft(_Draft kept) {
    _title.text = kept.title;
    _course.text = kept.course;
    _link.text = kept.link;
    _price.text = kept.price;
    _place.text = kept.place;
    _content.text = kept.content;
    _type = kept.type;
    _category = kept.category;
    _brandNew = kept.brandNew;
    _capacity = kept.capacity;
    _deadline = kept.deadline;
    _images = kept.images;
    _display = kept.display;
  }

  @override
  void dispose() {
    for (final controller in [_title, _course, _link, _price, _place, _content]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _hasPhotos => _type == MarketType.usedGoods || _type == MarketType.groupBuy;

  int? get _amount => int.tryParse(_price.text.replaceAll(',', ''));

  /// 지난 시각은 올릴 수 없다. 고칠 때 시각을 그대로 두면 지났어도 된다.
  bool get _isLate => _deadline != null && _deadline != _item?.deadline && _deadline!.isBefore(DateTime.now());

  /// 다 적지 않았으면 null이다.
  MarketDraft? get _draft {
    final type = _type!;
    final amount = type == MarketType.meal ? 0 : _amount;
    final title = _title.text.trim(), place = _place.text.trim(), content = _content.text.trim();
    final link = _link.text.trim();
    if (amount == null || amount > _maxPrice || title.isEmpty) return null;
    if (place.isEmpty || content.isEmpty) return null;
    if (type == MarketType.usedGoods ? _category == null : _deadline == null || _isLate) return null;
    if (type == MarketType.groupBuy && link.isEmpty) return null;
    return MarketDraft(
      type: type,
      title: title,
      price: amount,
      place: place,
      content: content,
      imageIds: [
        if (_hasPhotos)
          for (final image in _images) image.id,
      ],
      // 새 제품이었던 글은 서버가 정한 값이라 돌려보내지 않는다
      condition: _item == null || _item.brandNew ? 'GOOD' : _item.condition,
      brandNew: _brandNew,
      course: _category == ItemCategory.book ? _course.text.trim() : '',
      category: _category,
      linkUrl: link,
      capacity: _capacity,
      deadline: _deadline,
    );
  }

  Future<void> _upload(List<PlatformFile> files) async {
    final room = maxMarketImages - _images.length;
    if (files.length > room) showErrorNotice(context, '사진은 $maxMarketImages장까지 올릴 수 있어요.');
    setState(() => _uploading = true);
    final repository = ref.read(marketRepositoryProvider);
    for (final file in files.take(room)) {
      // 한 장이 실패해도 나머지는 올린다
      await attempt(context, () async {
        final added = await repository.uploadImage(file.path!, file.name);
        if (mounted) setState(() => _images = [..._images, added]);
      });
      if (!mounted) return;
    }
    setState(() => _uploading = false);
  }

  Future<void> _send() async {
    final draft = _draft;
    if (draft == null || _sending) return;
    setState(() => _sending = true);
    final repository = ref.read(marketRepositoryProvider);
    var id = _item?.id;
    final sent = await attempt(context, () async {
      if (id == null) {
        id = await repository.create(draft, _display);
      } else {
        await repository.update(id!, draft);
      }
    });
    if (!mounted) return;
    if (!sent) {
      setState(() => _sending = false);
      return;
    }
    AppHaptics.success();
    showNotice(context, _item == null ? '글을 올렸어요' : '글을 고쳤어요');
    refreshMarket(ref, id!);
    if (_item == null) {
      context.pushReplacement('/market/$id');
    } else {
      context.canPop() ? context.pop() : context.go('/market/$id');
    }
  }

  // 고르는 칸은 고칠 때만 견준다. 새 글에서는 직접 적거나 넣은 것이 있을 때만 묻는다
  bool _isChanged() {
    final item = _item, detail = widget.detail;
    return _title.text != (item?.title ?? '') ||
        _course.text != (item?.course ?? '') ||
        _link.text != (item?.linkUrl ?? '') ||
        _price.text != (item == null ? '' : commaText(item.price)) ||
        _place.text != (item?.place ?? '') ||
        _content.text != (detail?.content ?? '') ||
        _deadline != item?.deadline ||
        !listEquals(
          [for (final image in _images) image.id],
          [for (final image in detail?.images ?? const []) image.id],
        ) ||
        (item != null &&
            (_category != item.category || _brandNew != item.brandNew || _capacity != (item.capacity ?? 4)));
  }

  void _redraw([String? _]) => setState(() {});

  void _setType(MarketType? type) {
    FocusScope.of(context).unfocus();
    setState(() => _type = type);
  }

  @override
  Widget build(BuildContext context) {
    final type = _type;
    // 종류를 다시 고르는 동안에도 적은 것은 남아 있다
    return LeaveGuard(
      isChanged: _isChanged,
      child: type == null ? _TypePicker(onPick: _setType) : _fields(type),
    );
  }

  Widget _fields(MarketType type) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            // 종류를 바꾸면 처음부터 보인다
            key: ValueKey(type),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: AppSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TypeRow(type: type, onChange: _item == null ? () => _setType(null) : null),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.s20,
                    children: [
                      if (_hasPhotos) _photos(),
                      ...switch (type) {
                        MarketType.usedGoods => _usedGoods(),
                        MarketType.groupBuy => _groupBuy(),
                        MarketType.meal => _meal(),
                        MarketType.errand => _errand(),
                      },
                      if (_item == null) _nameField(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        BottomDock(
          child: AppButton(
            label: _sending ? '올리고 있어요' : (_item == null ? '올리기' : '고친 내용 올리기'),
            onPressed: _draft == null || _uploading || _sending ? null : _send,
          ),
        ),
      ],
    );
  }

  List<Widget> _usedGoods() => [
    _text('제목', _title, maxLength: 100),
    ChipField(
      label: '분류',
      options: [for (final category in ItemCategory.values) (category, category.label)],
      selected: _category,
      onSelect: (category) => setState(() => _category = category),
    ),
    if (_category == ItemCategory.book) _text('과목 (안 적어도 돼요)', _course, maxLength: 50),
    ChipField(
      label: '물건 상태',
      options: const [(false, '쓰던 물건'), (true, '새 제품')],
      selected: _brandNew,
      onSelect: (brandNew) => setState(() => _brandNew = brandNew),
    ),
    FieldPair(
      money: _money('가격', hint: '0이면 나눔'),
      other: _text('만날 곳', _place, maxLength: 50),
    ),
    ?_priceError(),
    _description('설명', hint: '언제 샀는지, 긁히거나 고장 난 곳이 있는지 적어 주세요'),
  ];

  List<Widget> _groupBuy() => [
    _text('무엇을 같이 살까요?', _title, maxLength: 100),
    _text('상품 링크', _link, maxLength: 500, hint: '판매 페이지 주소를 붙여 넣어 주세요', keyboardType: TextInputType.url),
    FieldPair(money: _money('1명이 낼 돈'), other: _people('모을 인원 (나 포함)')),
    ?_priceError(),
    if (_amount case final amount? when amount > 0 && amount <= _maxPrice)
      Text('모두 모이면 ${commaText(amount * _capacity)}원이에요.', style: Theme.of(context).textTheme.bodyMedium),
    _when('마감'),
    ?_lateError(),
    _text('나눌 곳', _place, maxLength: 50),
    _description('설명', hint: '어떻게 나누는지, 언제 도착하는지 적어 주세요'),
  ];

  List<Widget> _meal() => [
    _text('제목', _title, maxLength: 100),
    _when('언제 먹을까요?'),
    ?_lateError(),
    _text('어디에서 먹을까요?', _place, maxLength: 50),
    _people('몇 명이 먹을까요? (나 포함)'),
    _description('설명', hint: '어디에서 만날지, 어떤 자리인지 적어 주세요'),
  ];

  List<Widget> _errand() => [
    const _ForbiddenNotice(),
    _text('어떤 일을 부탁할까요?', _title, maxLength: 100),
    _money('사례금'),
    ?_priceError(),
    _when('언제까지'),
    ?_lateError(),
    _text('어디에서 할까요?', _place, maxLength: 50, hint: '예: 학생회관 택배 보관함'),
    _description('설명', hint: '해야 할 일을 자세히 적어 주세요'),
  ];

  Widget _photos() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s8,
    children: [
      PhotoField(
        images: _images,
        uploading: _uploading,
        onPicked: _upload,
        onRemove: (removed) => setState(() => _images = [..._images.where((image) => image.id != removed.id)]),
      ),
      Text(
        keepWords('얼굴이나 이름, 연락처가 나온 사진은 올리지 마세요. 사진 주소를 아는 사람은 로그인하지 않아도 볼 수 있어요.'),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ],
  );

  Widget _text(
    String label,
    TextEditingController controller, {
    required int maxLength,
    String? hint,
    TextInputType? keyboardType,
  }) => AppTextField(
    label: label,
    hint: hint,
    controller: controller,
    maxLength: maxLength,
    keyboardType: keyboardType,
    onChanged: _redraw,
  );

  Widget _description(String label, {String? hint}) => AppTextField(
    label: label,
    hint: hint,
    controller: _content,
    minLines: 3,
    maxLines: 10,
    maxLength: 2000,
    onChanged: _redraw,
  );

  Widget _money(String label, {String? hint}) => AppTextField(
    label: label,
    hint: hint,
    controller: _price,
    keyboardType: TextInputType.number,
    inputFormatters: const [_CommaFormatter()],
    suffixIcon: Padding(
      padding: const EdgeInsets.only(right: AppSpace.s16),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text('원', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.fgSubtle)),
      ),
    ),
    onChanged: (_) {
      _redraw();
      _showPriceError();
    },
  );

  Widget _people(String label) => PeopleField(
    label: label,
    count: _capacity,
    least: _item?.participantCount ?? 0,
    onChanged: (count) => setState(() => _capacity = count),
  );

  Widget _when(String label) =>
      WhenField(label: label, at: _deadline, onChanged: (at) => setState(() => _deadline = at));

  Widget? _priceError() =>
      (_amount ?? 0) > _maxPrice ? KeyedSubtree(key: _priceErrorKey, child: _error('금액은 1억 원까지 적을 수 있어요.')) : null;

  // 금액 칸 아래에 나오는 까닭이 키보드 위의 버튼에 가리지 않게 한다
  void _showPriceError() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final error = _priceErrorKey.currentContext;
    if (error != null) Scrollable.ensureVisible(error, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
  });

  Widget? _lateError() => _isLate ? _error('지금보다 뒤의 시각을 골라 주세요.') : null;

  Widget _error(String text) =>
      Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.fgCritical));

  Widget _nameField() {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 만나서 거래하므로 익명은 고를 수 없다. 서버도 막는다
        ChipField(
          label: '이름을 어떻게 보여 줄까요?',
          options: [
            for (final display in [AuthorDisplay.partial, AuthorDisplay.full]) (display, display.label),
          ],
          selected: _display,
          onSelect: (display) => setState(() => _display = display),
        ),
        const SizedBox(height: AppSpace.s10),
        Text(_display.nameOf(widget.me), style: textTheme.bodyLarge),
        Text(keepWords('만나서 거래하는 곳이라 이름을 함께 보여 줘요.'), style: textTheme.bodyMedium),
      ],
    );
  }
}

/// 가장 먼저 묻는 종류.
class _TypePicker extends StatelessWidget {
  const _TypePicker({required this.onPick});

  final ValueChanged<MarketType> onPick;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
          child: Semantics(header: true, child: Text('무엇을 올릴까요?', style: textTheme.headlineMedium)),
        ),
        for (final (index, type) in MarketType.values.indexed) ...[
          if (index > 0) const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
          InkWell(
            onTap: () {
              AppHaptics.select();
              onPick(type);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
              child: Row(
                spacing: AppSpace.s16,
                children: [
                  LineIcon(type.icon, size: 28),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(type.label, style: textTheme.titleLarge),
                        Text(keepWords(type.hint), style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  LineIcon(_nextPath, size: 20, color: context.colors.fgSubtle),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 고른 종류와 "종류 바꾸기". 올린 글은 종류를 바꿀 수 없어 [onChange]가 null이다.
class _TypeRow extends StatelessWidget {
  const _TypeRow({required this.type, required this.onChange});

  final MarketType type;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        spacing: AppSpace.s10,
        children: [
          LineIcon(type.icon, size: 22),
          Expanded(child: Text(type.label, style: Theme.of(context).textTheme.labelLarge)),
          if (onChange != null) AppLinkButton(label: '종류 바꾸기', arrow: true, onPressed: onChange),
        ],
      ),
    ),
  );
}

/// 심부름으로 부탁할 수 없는 일.
class _ForbiddenNotice extends StatelessWidget {
  const _ForbiddenNotice();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s14),
      decoration: BoxDecoration(color: context.colors.bgBrandWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s12,
        children: [
          LineIcon(_alertPath, color: context.colors.fgBrand),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(keepWords('이런 부탁은 올릴 수 없어요'), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                Text(keepWords('대리 출석, 대리 시험, 과제 대행은 학교 규칙을 어기는 일이라 올리면 숨겨요.'), style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 숫자만 받고 세 자리마다 쉼표를 찍는다.
class _CommaFormatter extends TextInputFormatter {
  const _CommaFormatter();

  // 1억 원을 넘으면 까닭을 알려 줄 수 있게 한 자리 더 받는다
  static const _maxDigits = 10;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > _maxDigits) return oldValue;
    final text = digits.isEmpty ? '' : commaText(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
