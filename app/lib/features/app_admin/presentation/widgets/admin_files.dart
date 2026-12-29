import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/format.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/admin.dart';
import '../providers/admin_providers.dart';
import 'admin_parts.dart';

// 세로로 긴 캡처가 화면을 다 차지하지 않게 한다. 누르면 크게 보인다
const _maxPhotoHeight = 240.0;

/// 문의와 신고에 붙은 파일. 사진은 누르면 크게 보고, 문서는 눌러 저장한다.
class AdminFiles extends StatelessWidget {
  const AdminFiles(this.files, {super.key, this.side = AppSpace.s20});

  final List<AdminFile> files;

  /// 사진 양옆의 여백.
  final double side;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final file in files) file.contentType.startsWith('image/') ? _Photo(file, side: side) : _Document(file),
    ],
  );
}

class _Photo extends ConsumerWidget {
  const _Photo(this.file, {required this.side});

  final AdminFile file;
  final double side;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = adminFileProvider(file.path), async = ref.watch(provider), bytes = async.value;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side, vertical: AppSpace.s6),
      child: bytes == null
          ? async.hasError && !async.isLoading
                ? SectionFailed('사진을 불러오지 못했어요.', onRetry: () => ref.invalidate(provider))
                : const Skeleton(height: 220, radius: AppRadius.r3)
          : Semantics(
              button: true,
              label: '${file.name} 크게 보기',
              child: GestureDetector(
                onTap: () => showImageViewer(context, (name: file.name, contentType: file.contentType, bytes: bytes)),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.r3),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: _maxPhotoHeight),
                      child: Image.memory(bytes, excludeFromSemantics: true),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _Document extends ConsumerStatefulWidget {
  const _Document(this.file);

  final AdminFile file;

  @override
  ConsumerState<_Document> createState() => _DocumentState();
}

class _DocumentState extends ConsumerState<_Document> with AdminAction {
  Future<void> _save() => run(() async {
    final AdminFile(:name, :contentType, :path) = widget.file;
    final bytes = await ref.read(adminRepositoryProvider).getFile(path);
    if (mounted) await saveFile(context, (name: name, contentType: contentType, bytes: bytes));
  });

  @override
  Widget build(BuildContext context) => AppRow(
    label: widget.file.name,
    value: isBusy ? '받고 있어요' : sizeLabel(widget.file.sizeBytes),
    onTap: isBusy ? null : _save,
  );
}
