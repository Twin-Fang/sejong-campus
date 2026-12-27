import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/pick_photos.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../club_providers.dart';
import 'club_parts.dart';
import 'event_photo.dart';

/// 나와 운영진만 받을 수 있는 사진 한 장을 고르는 대로 올린다. 붙이는 것은 신청할 때 한다.
class PhotoPick extends ConsumerStatefulWidget {
  const PhotoPick({
    super.key,
    required this.label,
    required this.isReceipt,
    required this.fileId,
    required this.onChanged,
    this.action,
  });

  final String label;

  /// 송금 캡처인지. 아니면 질문에 답하는 사진이다.
  final bool isReceipt;
  final String? fileId;
  final ValueChanged<String?> onChanged;

  /// 고르기 전 버튼의 글. 없으면 "(이름) 올리기"다.
  final String? action;

  @override
  ConsumerState<PhotoPick> createState() => _PhotoPickState();
}

class _PhotoPickState extends ConsumerState<PhotoPick> {
  bool _uploading = false;

  Future<void> _pick() async {
    final repository = ref.read(clubEventFormRepositoryProvider);
    setState(() => _uploading = true);
    try {
      final file = await pickPhoto();
      if (file == null || !mounted) return;
      String? id;
      await attempt(context, () async {
        final bytes = await file.readAsBytes();
        id = await (widget.isReceipt
            ? repository.uploadReceipt(file.name, bytes)
            : repository.uploadPhoto(file.name, bytes));
      });
      if (id != null && mounted) widget.onChanged(id);
    } on PlatformException {
      if (mounted) showErrorNotice(context, '사진을 가져오지 못했어요. 다시 골라 주세요.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fileId = widget.fileId, pick = _uploading ? null : _pick;
    if (fileId == null) {
      return AppButton(
        label: _uploading ? '올리고 있어요' : widget.action ?? '${widget.label} 올리기',
        neutral: true,
        onPressed: pick,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpace.s8),
        EventPhoto(photoKey: (applicant: null, fileId: fileId), name: '내가 올린 ${widget.label}', height: 180),
        ClubButtons([
          (_uploading ? '올리고 있어요' : '다시 고르기', pick),
          ('빼기', _uploading ? null : () => widget.onChanged(null)),
        ]),
      ],
    );
  }
}
