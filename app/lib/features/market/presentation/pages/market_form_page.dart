import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../domain/entities/market_community.dart';
import '../../domain/entities/market_item.dart';
import '../../market_providers.dart';
import '../providers/market_data_providers.dart';
import '../widgets/content_menu.dart';
import '../widgets/photo_field.dart';

const _maxPrice = 1000000;

/// 책 올리기와 고치기. [id]를 주면 고친다.
class MarketFormPage extends ConsumerWidget {
  const MarketFormPage({super.key, required this.seller, this.id});

  final MarketSeller seller;
  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return _Form(seller: seller);
    final found = ref.watch(marketDetailProvider(id));
    final detail = found.value;
    if (detail != null && !found.isReloading && detail.mine) return _Form(seller: seller, detail: detail);
    return BackScaffold(
      title: '책 정보 고치기',
      body: detail != null && !found.isReloading
          ? const MessageView(scene: SolidScene.lost, message: '내가 올린 책만 고칠 수 있어요')
          : found.hasError && !found.isLoading
          ? MessageView.error(found.error!, onRetry: () => ref.invalidate(marketDetailProvider(id)))
          : const SkeletonList(),
    );
  }
}

/// 사진은 고르는 대로 올리고, 글을 올릴 때 붙인다.
class _Form extends ConsumerStatefulWidget {
  const _Form({required this.seller, this.detail});

  final MarketSeller seller;
  final MarketDetail? detail;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final _item = widget.detail?.item;
  late final _title = TextEditingController(text: _item?.title);
  late final _course = TextEditingController(text: _item?.course);
  late final _price = TextEditingController(text: _item?.price.toString());
  late final _place = TextEditingController(text: _item?.place);
  late final _content = TextEditingController(text: widget.detail?.content);
  late BookCondition? _condition = _item?.condition;
  late List<MarketImage> _images = widget.detail?.images ?? const [];
  var _display = AuthorDisplay.partial;
  var _uploading = false;
  var _sending = false;

  @override
  void dispose() {
    for (final controller in [_title, _course, _price, _place, _content]) {
      controller.dispose();
    }
    super.dispose();
  }

  int? get _amount => int.tryParse(_price.text.trim());

  MarketDraft? get _draft {
    final amount = _amount, condition = _condition;
    final title = _title.text.trim(), place = _place.text.trim(), content = _content.text.trim();
    if (amount == null || amount < 0 || amount > _maxPrice || condition == null) return null;
    if (title.isEmpty || place.isEmpty || content.isEmpty) return null;
    return MarketDraft(
      title: title,
      course: _course.text.trim(),
      price: amount,
      condition: condition,
      place: place,
      content: content,
      imageIds: [for (final image in _images) image.id],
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
    ref.invalidate(marketListProvider);
    if (_item == null) {
      context.pushReplacement('/market/$id');
    } else {
      ref.invalidate(marketDetailProvider(id!));
      context.canPop() ? context.pop() : context.go('/market/$id');
    }
  }

  void _redraw([String? _]) => setState(() {});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600);
    final editing = _item != null;
    final priceError = switch (_price.text.trim()) {
      '' => null,
      _ => switch (_amount) {
        null || < 0 => '가격은 숫자로 적어 주세요.',
        > _maxPrice => '가격은 100만 원까지 적을 수 있어요.',
        _ => null,
      },
    };
    return BackScaffold(
      title: editing ? '책 정보 고치기' : '책 올리기',
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpace.s20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s20,
                children: [
                  PhotoField(
                    images: _images,
                    uploading: _uploading,
                    onPicked: _upload,
                    onRemove: (removed) =>
                        setState(() => _images = [..._images.where((image) => image.id != removed.id)]),
                  ),
                  Text(
                    keepWords('얼굴이나 이름, 연락처가 나온 사진은 올리지 마세요. 사진 주소를 아는 사람은 로그인하지 않아도 볼 수 있어요.'),
                    style: textTheme.bodyMedium,
                  ),
                  AppTextField(label: '책 제목', controller: _title, maxLength: 100, onChanged: _redraw),
                  AppTextField(label: '과목 (안 적어도 돼요)', controller: _course, maxLength: 50),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.s8,
                    children: [
                      AppTextField(
                        label: '가격 (원)',
                        hint: '0을 적으면 나눔이에요',
                        controller: _price,
                        keyboardType: TextInputType.number,
                        maxLength: 7,
                        onChanged: _redraw,
                      ),
                      if (priceError != null)
                        Text(priceError, style: textTheme.bodyMedium?.copyWith(color: context.colors.fgCritical)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.s8,
                    children: [
                      Text('책 상태', style: label),
                      Wrap(
                        spacing: AppSpace.s8,
                        runSpacing: AppSpace.s8,
                        children: [
                          for (final condition in BookCondition.values)
                            AppChip(
                              label: condition.label,
                              selected: condition == _condition,
                              onTap: () => setState(() => _condition = condition),
                            ),
                        ],
                      ),
                    ],
                  ),
                  AppTextField(
                    label: '만날 곳',
                    hint: '예: 학생회관 1층',
                    controller: _place,
                    maxLength: 50,
                    onChanged: _redraw,
                  ),
                  AppTextField(
                    label: '설명',
                    hint: '몇 판인지, 필기나 찢어진 곳이 있는지 적어 주세요',
                    controller: _content,
                    minLines: 5,
                    maxLines: 10,
                    maxLength: 2000,
                    onChanged: _redraw,
                  ),
                  if (!editing)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.s8,
                      children: [
                        Text('이름을 어떻게 보여 줄까요?', style: label),
                        // 만나서 거래하므로 익명은 고를 수 없다. 서버도 막는다
                        Wrap(
                          spacing: AppSpace.s8,
                          runSpacing: AppSpace.s8,
                          children: [
                            for (final display in [AuthorDisplay.partial, AuthorDisplay.full])
                              AppChip(
                                label: display.label,
                                selected: _display == display,
                                onTap: () => setState(() => _display = display),
                              ),
                          ],
                        ),
                        Text(widget.seller.labelFor(_display), style: textTheme.bodyLarge),
                        Text(keepWords('만나서 거래하는 곳이라 익명으로는 올릴 수 없어요. 올린 뒤에는 바꿀 수 없어요.'), style: textTheme.bodyMedium),
                      ],
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s12),
            child: AppButton(
              label: _sending
                  ? '올리고 있어요'
                  : editing
                  ? '고친 내용 올리기'
                  : '올리기',
              onPressed: _draft == null || _uploading || _sending ? null : _send,
            ),
          ),
        ],
      ),
    );
  }
}
