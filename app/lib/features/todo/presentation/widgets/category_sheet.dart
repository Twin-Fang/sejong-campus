import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/todo.dart';
import '../../domain/repositories/todo_repository.dart';
import '../../todo_providers.dart';
import '../todo_labels.dart';

const _checkPath = 'M5 12.500l4.500 4.500L19 7.500';
const _toneSize = 32.0;

/// 분류 하나를 더하거나 이름과 색을 고치고 지우는 창을 연다. [category]가 없으면 더한다. [count]는 지금 있는 분류의 수다.
Future<void> showCategorySheet(
  BuildContext context, {
  required TodoCategory? category,
  required int count,
  required VoidCallback onSaved,
}) => showAppBottomSheet<void>(
  context,
  builder: (_) => _CategorySheet(page: context, category: category, count: count, onSaved: onSaved),
);

class _CategorySheet extends ConsumerStatefulWidget {
  const _CategorySheet({required this.page, required this.category, required this.count, required this.onSaved});

  /// 창을 닫은 뒤에 알림을 띄울 화면.
  final BuildContext page;
  final TodoCategory? category;
  final int count;
  final VoidCallback onSaved;

  @override
  ConsumerState<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends ConsumerState<_CategorySheet> {
  late final _name = TextEditingController(text: widget.category?.name);
  late int _tone = widget.category?.tone ?? widget.count % toneNames.length;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _act(
    Future<void> Function(TodoRepository repository) action,
    String done, {
    NoticeKind kind = NoticeKind.done,
  }) async {
    setState(() => _busy = true);
    final ok = await attempt(context, () => action(ref.read(todoRepositoryProvider)));
    if (!mounted) return;
    if (!ok) return setState(() => _busy = false);
    AppHaptics.light();
    Navigator.pop(context);
    if (!widget.page.mounted) return;
    showNotice(widget.page, done, kind: kind);
    widget.onSaved();
  }

  Future<void> _save() {
    final name = _name.text.trim();
    return switch (widget.category) {
      null => _act((repository) => repository.createCategory(name, _tone), '분류를 더했어요'),
      TodoCategory(:final id, :final friendsVisible) => _act(
        (repository) =>
            repository.updateCategory(TodoCategory(id: id, name: name, tone: _tone, friendsVisible: friendsVisible)),
        '저장했어요',
      ),
    };
  }

  Future<void> _delete(TodoCategory category) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '이 분류를 지울까요?',
      message: '${category.name}에 적은 할 일과 지난 기록도 함께 지우고 되돌릴 수 없어요.',
      confirmLabel: '지우기',
    );
    if (!confirmed || !mounted) return;
    await _act((repository) => repository.deleteCategory(category.id), '분류를 지웠어요', kind: NoticeKind.undone);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final category = widget.category;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      category == null ? '분류 더하기' : '분류 고치기',
                      style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s14),
                  AppTextField(
                    label: '이름',
                    hint: '전공 공부',
                    controller: _name,
                    maxLength: maxCategoryName,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: AppSpace.s20),
                  Text('색', style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
                  const SizedBox(height: AppSpace.s4),
                  Row(children: [for (final (tone, name) in toneNames.indexed) _toneButton(tone, name)]),
                  const SizedBox(height: AppSpace.s20),
                ],
              ),
            ),
          ),
          // 마지막 하나는 지울 수 없다
          if (category != null && widget.count > 1) ...[
            AppButton(label: '분류 지우기', neutral: true, onPressed: _busy ? null : () => _delete(category)),
            const SizedBox(height: AppSpace.s8),
          ],
          ListenableBuilder(
            listenable: _name,
            builder: (_, _) => AppButton(
              label: category == null ? '더하기' : '저장하기',
              onPressed: _busy || _name.text.trim().isEmpty ? null : _save,
            ),
          ),
        ],
      ),
    );
  }

  Widget _toneButton(int tone, String name) {
    final color = context.colors.todoTones[tone], isPicked = tone == _tone;
    void pick() {
      AppHaptics.select();
      setState(() => _tone = tone);
    }

    return Semantics(
      label: name,
      button: true,
      selected: isPicked,
      excludeSemantics: true,
      onTap: pick,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: pick,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, AppSpace.s6, AppSpace.s12, AppSpace.s6),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: isPicked ? color : color.withValues(alpha: 0), width: AppSize.selectedStroke),
            ),
            child: Container(
              width: _toneSize,
              height: _toneSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              child: isPicked ? const LineIcon(_checkPath, size: 18, color: AppColors.onSolid, strokeWidth: 3) : null,
            ),
          ),
        ),
      ),
    );
  }
}
