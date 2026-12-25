import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/showcase.dart';
import '../../showcase_providers.dart';
import '../providers/showcase_data_providers.dart';
import '../widgets/color_swatches.dart';
import '../widgets/image_field.dart';
import '../widgets/pick_image.dart';

/// 등록 신청. [id]가 있으면 내 신청을 고친다.
class ShowcaseFormPage extends ConsumerWidget {
  const ShowcaseFormPage({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return const BackScaffold(title: '내 앱 올리기', body: _Form());
    return BackScaffold(
      title: '신청 고치기',
      body: switch (ref.watch(myShowcasesProvider)) {
        AsyncValue(value: final items?, isReloading: false) => switch (items
            .where((item) => item.showcase.id == id)
            .firstOrNull) {
          final item? => _Form(initial: item.showcase),
          null => const MessageView(scene: SolidScene.lost, message: '신청을 찾지 못했어요. 이미 지웠을 수 있어요.'),
        },
        AsyncValue(isLoading: true) => const SkeletonForm(),
        AsyncValue(:final error?) => MessageView.error(error, onRetry: () => ref.invalidate(myShowcasesProvider)),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({this.initial});

  final Showcase? initial;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _summary = TextEditingController(text: widget.initial?.summary);
  late final _description = TextEditingController(text: widget.initial?.description);
  late final _maker = TextEditingController(text: widget.initial?.maker);
  late final _webUrl = TextEditingController(text: widget.initial?.webUrl);
  late final _appUrl = TextEditingController(text: widget.initial?.appUrl);
  late ShowcaseCategory? _category = widget.initial?.category;
  late String _color = widget.initial?.color ?? posterColors.first;

  /// 이미 올려 둔 파일. 새로 고른 이미지는 올린 뒤에 채워서, 다시 신청해도 한 번만 올린다.
  late String? _imageId = widget.initial?.imageId;
  late String? _imageUrl = widget.initial?.imageUrl;
  PickedImage? _picked;
  bool _sending = false;

  @override
  void dispose() {
    for (final controller in [_name, _summary, _description, _maker, _webUrl, _appUrl]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _isChanged() {
    final initial = widget.initial;
    return _name.text != (initial?.name ?? '') ||
        _summary.text != (initial?.summary ?? '') ||
        _description.text != (initial?.description ?? '') ||
        _maker.text != (initial?.maker ?? '') ||
        _webUrl.text != (initial?.webUrl ?? '') ||
        _appUrl.text != (initial?.appUrl ?? '') ||
        _category != initial?.category ||
        _color != (initial?.color ?? posterColors.first) ||
        _picked != null ||
        _imageUrl != initial?.imageUrl;
  }

  Future<void> _pickImage() async {
    final picked = await pickImage(context);
    if (picked == null || !mounted) return;
    setState(() {
      _picked = picked;
      _imageId = null;
      _imageUrl = null;
    });
  }

  void _removeImage() => setState(() {
    _picked = null;
    _imageId = null;
    _imageUrl = null;
  });

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sending = true);
    try {
      final repository = ref.read(showcaseRepositoryProvider);
      final picked = _picked;
      if (picked != null) _imageId ??= await repository.uploadImage(picked.name, picked.bytes);
      await repository.save(
        widget.initial?.id,
        ShowcaseDraft(
          name: _name.text.trim(),
          summary: _summary.text.trim(),
          description: _description.text.trim(),
          category: _category,
          maker: _maker.text.trim(),
          webUrl: _webUrl.text.trim(),
          appUrl: _appUrl.text.trim(),
          color: _color,
          imageFileId: _imageId,
        ),
      );
      if (!mounted) return;
      AppHaptics.success();
      showNotice(context, '신청했어요. 승인하면 목록에 보여 드릴게요.');
      ref.invalidate(myShowcasesProvider);
      ref.invalidate(showcaseListProvider);
      context.canPop() ? context.pop(true) : context.go('/services/mine');
    } catch (error) {
      if (!mounted) return;
      AppHaptics.error();
      showErrorNotice(context, errorMessageOf(error));
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold);
    return LeaveGuard(
      isChanged: _isChanged,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpace.s20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                if (widget.initial != null) ...[
                  Text('고치면 다시 승인을 기다려요. 승인할 때까지 목록에서 빠져요.', style: textTheme.bodyMedium),
                  const SizedBox(height: AppSpace.s20),
                ],
                AppTextField(label: '서비스 이름', controller: _name, maxLength: 30, textInputAction: TextInputAction.next),
                const SizedBox(height: AppSpace.s20),
                AppTextField(
                  label: '한 줄 소개',
                  controller: _summary,
                  maxLength: 60,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpace.s20),
                Text('분야', style: label),
                const SizedBox(height: AppSpace.s8),
                Wrap(
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s8,
                  children: [
                    for (final category in ShowcaseCategory.values)
                      AppChip(
                        label: category.label,
                        selected: _category == category,
                        onTap: () => setState(() => _category = category),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.s20),
                AppTextField(
                  label: '자세한 소개',
                  controller: _description,
                  maxLength: 2000,
                  minLines: 5,
                  maxLines: 10,
                  keyboardType: TextInputType.multiline,
                ),
                const SizedBox(height: AppSpace.s20),
                AppTextField(
                  label: '만든 사람이나 팀 이름',
                  controller: _maker,
                  maxLength: 30,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpace.s20),
                AppTextField(
                  label: '웹 주소',
                  hint: 'https://',
                  controller: _webUrl,
                  maxLength: 500,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpace.s20),
                AppTextField(
                  label: '앱 주소',
                  hint: 'https://',
                  controller: _appUrl,
                  maxLength: 500,
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: AppSpace.s8),
                Text('웹이나 앱 주소를 하나 이상 적어 주세요.', style: textTheme.bodyMedium),
                const SizedBox(height: AppSpace.s20),
                Text('포스터 색', style: label),
                const SizedBox(height: AppSpace.s8),
                ColorSwatches(selected: _color, onChanged: (color) => setState(() => _color = color)),
                const SizedBox(height: AppSpace.s20),
                Text('이미지', style: label),
                const SizedBox(height: AppSpace.s8),
                ImageField(
                  bytes: _picked?.bytes,
                  url: _imageUrl,
                  onPick: _sending ? null : _pickImage,
                  onRemove: _sending ? null : _removeImage,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: AppButton(
              label: _sending ? '신청하고 있어요' : (widget.initial == null ? '신청하기' : '고쳐서 다시 신청하기'),
              onPressed: _sending ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}
