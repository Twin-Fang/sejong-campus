import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../community_providers.dart';
import '../../domain/entities/attachment.dart';
import '../providers/community_data_providers.dart';

const clipPath = 'M19 11.5l-7.6 7.6a4.6 4.6 0 0 1-6.5-6.5l8-8a3.1 3.1 0 0 1 4.4 4.4l-8 8a1.5 1.5 0 0 1-2.2-2.2l7.2-7.2';

/// 글에 붙은 사진과 파일. 사진은 누르면 크게 보고, 문서는 기기에 저장한다.
class Attachments extends StatelessWidget {
  const Attachments({super.key, required this.postId, required this.files});

  final String postId;
  final List<Attachment> files;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s12,
    children: [
      for (final file in files)
        if (file.isImage) _Photo(postId: postId, file: file),
      for (final file in files)
        if (!file.isImage) _Document(postId: postId, file: file),
    ],
  );
}

class _Photo extends ConsumerWidget {
  const _Photo({required this.postId, required this.file});

  final String postId;
  final Attachment file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = attachmentImageProvider((postId: postId, id: file.id));
    final async = ref.watch(provider);
    final bytes = async.value;
    if (bytes == null) {
      if (!async.hasError || async.isLoading) return const Skeleton(height: 220, radius: AppRadius.r3);
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton(onPressed: () => ref.invalidate(provider), child: const Text('사진을 불러오지 못했어요. 다시 불러오기')),
      );
    }
    return Semantics(
      button: true,
      label: '${file.name} 크게 보기',
      child: GestureDetector(
        onTap: () => showImageViewer(context, (name: file.name, contentType: file.contentType, bytes: bytes)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r3),
          child: Image.memory(bytes, fit: BoxFit.fitWidth, excludeFromSemantics: true),
        ),
      ),
    );
  }
}

class _Document extends ConsumerStatefulWidget {
  const _Document({required this.postId, required this.file});

  final String postId;
  final Attachment file;

  @override
  ConsumerState<_Document> createState() => _DocumentState();
}

class _DocumentState extends ConsumerState<_Document> {
  bool _busy = false;

  Future<void> _save() async {
    final file = widget.file;
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(communityRepositoryProvider).getFile(widget.postId, file.id);
      if (mounted) await saveFile(context, (name: file.name, contentType: file.contentType, bytes: bytes));
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.r3);
    return Material(
      color: context.colors.bgNeutralWeak,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: _busy ? null : _save,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s14),
          child: Row(
            spacing: AppSpace.s10,
            children: [
              LineIcon(clipPath, size: 22, color: context.colors.fgMuted),
              Expanded(child: Text(widget.file.name, style: textTheme.bodyLarge)),
              Text(_busy ? '받고 있어요' : sizeLabel(widget.file.sizeBytes), style: textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
