import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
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
const _removePath = 'M6 6l12 12M18 6L6 18';

/// 사진과 파일 고르기. 고르면 바로 올리고, 글을 올릴 때 id로 붙인다.
class AttachmentField extends ConsumerStatefulWidget {
  const AttachmentField({super.key, required this.files, required this.onChanged, required this.onBusy});

  final List<Attachment> files;
  final ValueChanged<List<Attachment>> onChanged;
  final ValueChanged<bool> onBusy;

  @override
  ConsumerState<AttachmentField> createState() => _AttachmentFieldState();
}

class _AttachmentFieldState extends ConsumerState<AttachmentField> {
  bool _busy = false;

  void _mark(bool busy) {
    setState(() => _busy = busy);
    widget.onBusy(busy);
  }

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
    _mark(true);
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
    if (mounted) _mark(false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final files = widget.files;
    final open = !_busy && files.length < _maxFiles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            AppButton(label: '사진 넣기', neutral: true, compact: true, onPressed: open ? () => _add(photos: true) : null),
            AppButton(label: '파일 넣기', neutral: true, compact: true, onPressed: open ? () => _add(photos: false) : null),
          ],
        ),
        const SizedBox(height: AppSpace.s8),
        Text(_busy ? '올리고 있어요' : '${files.length}/$_maxFiles개 · 하나에 10MB까지', style: textTheme.bodyMedium),
        for (final file in files)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s12),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                if (file.isImage)
                  AttachmentThumb(postId: null, id: file.id, size: 48)
                else
                  const SizedBox.square(dimension: 48, child: Center(child: LineIcon(clipPath))),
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
                  onPressed: _busy
                      ? null
                      : () => widget.onChanged([
                          for (final it in files)
                            if (it.id != file.id) it,
                        ]),
                  icon: const LineIcon(_removePath, size: 20),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
