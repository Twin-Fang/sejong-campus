import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../community_providers.dart';
import '../../domain/entities/attachment.dart';
import 'attachment_image.dart';
import 'attachments.dart';

// 서버(FilePurpose.COMMUNITY_ATTACHMENT)의 한도, 형식과 같다
const _maxFiles = 5;
const _maxBytes = 10 * 1024 * 1024;
const _photoTypes = {'jpg', 'jpeg', 'png', 'gif', 'webp'};
const _documentTypes = {'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'hwp', 'hwpx'};
const _removePath = 'M7 7l10 10M17 7L7 17';
const _photoPath =
    'M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM4.5 16l4.5-4.5 3.5 3.5 2.5-2.5 4.5 4.5M15.5 9v.1';
const _thumbSize = 104.0;
// 웹과 같은 SEED 팔레트의 blue-700, green-700
const _hangulColor = Color(0xFF217CF9);
const _excelColor = Color(0xFF079171);

/// 입력 칸 사이에 놓는 사진과 파일 넣기.
class AttachmentField extends StatefulWidget {
  const AttachmentField({super.key, required this.files, required this.onChanged, required this.onBusy});

  final List<Attachment> files;
  final ValueChanged<List<Attachment>> onChanged;
  final ValueChanged<bool> onBusy;

  @override
  State<AttachmentField> createState() => _AttachmentFieldState();
}

class _AttachmentFieldState extends State<AttachmentField> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AttachButtons(
        files: widget.files,
        onChanged: widget.onChanged,
        busy: _busy,
        onBusy: (busy) {
          setState(() => _busy = busy);
          widget.onBusy(busy);
        },
      ),
      AttachmentList(files: widget.files, onChanged: widget.onChanged, busy: _busy),
    ],
  );
}

/// 사진 버튼과 파일 버튼. 고르면 바로 올리고, 글을 올릴 때 id로 붙인다.
class AttachButtons extends ConsumerStatefulWidget {
  const AttachButtons({
    super.key,
    required this.files,
    required this.onChanged,
    required this.busy,
    required this.onBusy,
  });

  final List<Attachment> files;
  final ValueChanged<List<Attachment>> onChanged;
  final bool busy;
  final ValueChanged<bool> onBusy;

  @override
  ConsumerState<AttachButtons> createState() => _AttachButtonsState();
}

class _AttachButtonsState extends ConsumerState<AttachButtons> {
  /// 사진 보관함과 파일 앱이 달라 [photos]로 나눠 연다.
  Future<void> _add({required bool photos}) async {
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(
        // 여러 확장자로 거르면 한글 파일(hwp)을 고를 수 없는 기기가 있어, 고른 뒤에 거른다
        type: photos ? FileType.image : FileType.any,
        // iPhone은 HEIC 사진을 JPG로 받고, Android는 큰 사진을 다시 압축해 받는다. 두 옵션은 함께 쓸 수 없다
        compressionQuality: photos && !ios ? 80 : 0,
        darwinOptions: ios
            ? const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.compatible)
            : const DarwinOptions(),
      );
    } on PlatformException {
      if (mounted) showErrorNotice(context, '파일을 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
      return;
    }
    if (picked.isEmpty || !mounted) return;
    if (widget.files.length + picked.length > _maxFiles) {
      return showErrorNotice(context, '파일은 $_maxFiles개까지 붙일 수 있어요.');
    }
    widget.onBusy(true);
    try {
      var done = widget.files;
      for (final file in picked) {
        final type = file.extension?.toLowerCase();
        if (!_photoTypes.contains(type) && !_documentTypes.contains(type)) {
          showErrorNotice(context, '사진, PDF, 한글, 워드, 엑셀, 파워포인트 파일을 골라 주세요.');
          break;
        }
        final bytes = await file.readAsBytes();
        if (!mounted) return;
        if (bytes.length > _maxBytes) {
          showErrorNotice(context, '파일 하나에 10MB까지 올릴 수 있어요.');
          break;
        }
        done = [...done, await ref.read(communityRepositoryProvider).uploadFile(file.name, bytes)];
        if (!mounted) return;
        widget.onChanged(done);
      }
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (mounted) widget.onBusy(false);
  }

  Widget _button(String label, String path, {required bool photos}) {
    final open = !widget.busy && widget.files.length < _maxFiles;
    return TextButton.icon(
      onPressed: open ? () => _add(photos: photos) : null,
      style: TextButton.styleFrom(
        foregroundColor: context.colors.fgNeutral,
        disabledForegroundColor: context.colors.fgSubtle,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r3)),
      ),
      icon: LineIcon(path, size: 22, color: open ? context.colors.fgNeutral : context.colors.fgSubtle),
      label: Text(
        label,
        semanticsLabel: '$label 넣기',
        style: const TextStyle(fontSize: AppFont.s15, fontWeight: AppFont.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.files.length;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.s4,
      children: [
        _button('사진', _photoPath, photos: true),
        _button('파일', clipPath, photos: false),
        if (widget.busy || count > 0)
          Text(widget.busy ? '올리고 있어요' : '$count/$_maxFiles', style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

/// 넣은 사진은 타일로, 파일은 카드로 보여 준다.
class AttachmentList extends StatelessWidget {
  const AttachmentList({super.key, required this.files, required this.onChanged, required this.busy});

  final List<Attachment> files;
  final ValueChanged<List<Attachment>> onChanged;
  final bool busy;

  VoidCallback? _remove(Attachment file) => busy
      ? null
      : () => onChanged([
          for (final it in files)
            if (it.id != file.id) it,
        ]);

  @override
  Widget build(BuildContext context) {
    final photos = files.where((file) => file.isImage);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (photos.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.only(top: AppSpace.s10),
            child: Row(spacing: AppSpace.s10, children: [for (final file in photos) _photo(file)]),
          ),
        for (final file in files)
          if (!file.isImage) _document(context, file),
      ],
    );
  }

  Widget _photo(Attachment file) => Stack(
    children: [
      Semantics(
        image: true,
        label: file.name,
        child: AttachmentThumb(postId: null, id: file.id, size: _thumbSize),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: IconButton(
          tooltip: '${file.name} 빼기',
          onPressed: _remove(file),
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
  );

  Widget _document(BuildContext context, Attachment file) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final type = file.name.split('.').last.toUpperCase();
    return Container(
      margin: const EdgeInsets.only(top: AppSpace.s8),
      padding: const EdgeInsets.fromLTRB(AppSpace.s12, AppSpace.s10, AppSpace.s4, AppSpace.s10),
      decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
      child: Row(
        spacing: AppSpace.s12,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 40,
              height: 44,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(AppSpace.s2),
              decoration: BoxDecoration(
                color: switch (type) {
                  'PDF' => colors.fgBrand,
                  'HWP' || 'HWPX' => _hangulColor,
                  'XLS' || 'XLSX' => _excelColor,
                  _ => colors.fgMuted,
                },
                borderRadius: BorderRadius.circular(AppRadius.r2),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  type,
                  style: textTheme.labelSmall?.copyWith(color: AppColors.onSolid, fontWeight: AppFont.bold),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.bodyLarge),
                Text(sizeLabel(file.sizeBytes), style: textTheme.bodyMedium),
              ],
            ),
          ),
          IconButton(
            tooltip: '${file.name} 빼기',
            onPressed: _remove(file),
            icon: LineIcon(_removePath, size: 20, color: colors.fgSubtle),
          ),
        ],
      ),
    );
  }
}
