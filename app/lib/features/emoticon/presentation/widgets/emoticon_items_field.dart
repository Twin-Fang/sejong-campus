import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../domain/entities/emoticon.dart';
import '../../emoticon_providers.dart';
import 'emoticon_image.dart';

// 서버(EmoticonPackRequest, EmoticonItem, FilePurpose.EMOTICON_IMAGE)의 한도와 같다
const maxEmoticons = 24;
const _maxNameLength = 10;
const _maxBytes = 1024 * 1024;
const _imageTypes = {'png', 'webp'};

const _beforePath = 'm15 5-7 7 7 7';
const _afterPath = 'm9 6 6 6-6 6';
const _removePath = 'M7 7l10 10M17 7L7 17';

/// 묶음에 넣을 그림들. 고르는 대로 올리고, 이름을 적고 순서를 바꾼다.
class EmoticonItemsField extends ConsumerStatefulWidget {
  const EmoticonItemsField({super.key, required this.items, required this.onChanged, required this.onUploading});

  final List<EmoticonDraftItem> items;
  final ValueChanged<List<EmoticonDraftItem>> onChanged;
  final ValueChanged<bool> onUploading;

  @override
  ConsumerState<EmoticonItemsField> createState() => _EmoticonItemsFieldState();
}

class _EmoticonItemsFieldState extends ConsumerState<EmoticonItemsField> {
  String? _progress;

  Future<void> _pick() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(type: FileType.image);
    } on PlatformException {
      if (mounted) showErrorNotice(context, '그림을 가져오지 못했어요. 다시 골라 주세요.');
      return;
    }
    if (picked.isEmpty || !mounted) return;
    if (widget.items.length + picked.length > maxEmoticons) {
      showErrorNotice(context, '그림은 $maxEmoticons개까지 넣을 수 있어요.');
      return;
    }
    widget.onUploading(true);
    for (final (index, file) in picked.indexed) {
      setState(() => _progress = picked.length > 1 ? '${picked.length}개 가운데 ${index + 1}개째 올리고 있어요' : '올리고 있어요');
      final bytes = await file.readAsBytes();
      final problem = await _problemOf(file.extension, bytes);
      if (!mounted) return;
      if (problem != null) {
        showErrorNotice(context, '${file.name}: $problem');
        continue;
      }
      final done = await attempt(context, () async {
        final uploaded = await ref.read(emoticonRepositoryProvider).uploadImage(file.name, bytes);
        if (mounted) widget.onChanged([...widget.items, (id: null, fileId: uploaded.id, name: '', url: uploaded.url)]);
      });
      if (!mounted) return;
      if (!done) break;
      // 방금 넣은 것이 부모를 거쳐 widget.items에 들어온 뒤에 다음 것을 넣는다
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    setState(() => _progress = null);
    widget.onUploading(false);
  }

  /// 올릴 수 없으면 까닭을 준다. 움직이는 그림은 서버가 거른다.
  static Future<String?> _problemOf(String? extension, Uint8List bytes) async {
    if (!_imageTypes.contains(extension?.toLowerCase())) return 'PNG나 WEBP 그림을 골라 주세요.';
    if (bytes.length > _maxBytes) return '그림 하나에 1MB까지 올릴 수 있어요.';
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final image = await ui.ImageDescriptor.encoded(buffer);
      final isSquare = image.width == image.height;
      image.dispose();
      buffer.dispose();
      return isSquare ? null : '가로와 세로가 같은 그림을 골라 주세요.';
    } catch (_) {
      return '그림을 열지 못했어요. 다른 그림을 골라 주세요.';
    }
  }

  void _move(int from, int to) {
    final items = [...widget.items];
    items.insert(to, items.removeAt(from));
    widget.onChanged(items);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s12,
    children: [
      for (final (index, item) in widget.items.indexed)
        _Item(
          key: ValueKey(item.id ?? item.fileId),
          item: item,
          index: index,
          isLast: index == widget.items.length - 1,
          onName: (name) => widget.onChanged([
            for (final (at, it) in widget.items.indexed)
              at == index ? (id: it.id, fileId: it.fileId, name: name, url: it.url) : it,
          ]),
          onMove: (to) => _move(index, to),
          onRemove: () => widget.onChanged([...widget.items]..removeAt(index)),
        ),
      AppButton(
        label: _progress ?? '그림 넣기',
        neutral: true,
        onPressed: _progress != null || widget.items.length >= maxEmoticons ? null : _pick,
      ),
    ],
  );
}

class _Item extends StatefulWidget {
  const _Item({
    super.key,
    required this.item,
    required this.index,
    required this.isLast,
    required this.onName,
    required this.onMove,
    required this.onRemove,
  });

  final EmoticonDraftItem item;
  final int index;
  final bool isLast;
  final ValueChanged<String> onName;
  final ValueChanged<int> onMove;
  final VoidCallback onRemove;

  @override
  State<_Item> createState() => _ItemState();
}

class _ItemState extends State<_Item> {
  late final _name = TextEditingController(text: widget.item.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = widget.index, order = index + 1;
    Widget action(String label, String path, VoidCallback? onPressed) => IconButton(
      tooltip: '$order번째 그림 $label',
      onPressed: onPressed,
      icon: Opacity(opacity: onPressed == null ? .3 : 1, child: LineIcon(path, size: 20)),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s12,
      children: [
        Column(
          children: [
            EmoticonCover(widget.item.url, size: 88),
            if (index == 0) Text('대표 그림', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: '$order번째 그림 이름',
                child: AppTextField(
                  hint: '예: 안녕',
                  controller: _name,
                  maxLength: _maxNameLength,
                  onChanged: widget.onName,
                ),
              ),
              Row(
                children: [
                  action('앞으로 옮기기', _beforePath, index == 0 ? null : () => widget.onMove(index - 1)),
                  action('뒤로 옮기기', _afterPath, widget.isLast ? null : () => widget.onMove(index + 1)),
                  action('빼기', _removePath, widget.onRemove),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
