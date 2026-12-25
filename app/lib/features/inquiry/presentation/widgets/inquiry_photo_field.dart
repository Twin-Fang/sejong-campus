import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/pick_photos.dart';

/// 문의 하나에 붙일 수 있는 사진 수. 서버(FilePurpose.INQUIRY_IMAGE)와 같다.
const maxInquiryImages = 5;

const inquiryPhotoSize = 88.0;
const _removePath = 'M7 7l10 10M17 7L7 17';

/// 올린 사진. [path]는 이 기기에 있는 원본이다.
typedef UploadedPhoto = ({String id, String path});

/// 올린 사진들과 사진 넣기 칸.
class InquiryPhotoField extends StatelessWidget {
  const InquiryPhotoField({
    super.key,
    required this.photos,
    required this.uploading,
    required this.onPicked,
    required this.onRemove,
  });

  final List<UploadedPhoto> photos;
  final bool uploading;
  final ValueChanged<List<PlatformFile>> onPicked;
  final ValueChanged<UploadedPhoto> onRemove;

  Future<void> _pick(BuildContext context) async {
    try {
      final files = await pickPhotos();
      if (files.isNotEmpty) onPicked(files);
    } on PlatformException {
      if (context.mounted) showErrorNotice(context, '사진을 가져오지 못했어요. 다시 골라 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(AppRadius.r3);
    return Wrap(
      spacing: AppSpace.s10,
      runSpacing: AppSpace.s10,
      children: [
        for (final (index, photo) in photos.indexed)
          Stack(
            children: [
              ClipRRect(
                borderRadius: radius,
                child: Image.file(
                  File(photo.path),
                  width: inquiryPhotoSize,
                  height: inquiryPhotoSize,
                  fit: BoxFit.cover,
                  // 원본 크기로 풀면 메모리를 많이 쓴다
                  cacheWidth: (inquiryPhotoSize * MediaQuery.devicePixelRatioOf(context)).round(),
                  semanticLabel: '올린 사진 ${index + 1}',
                  errorBuilder: (_, _, _) => SizedBox.square(
                    dimension: inquiryPhotoSize,
                    child: ColoredBox(color: colors.bgNeutralWeak),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  tooltip: '사진 ${index + 1} 빼기',
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(backgroundColor: Colors.black),
                  onPressed: () => onRemove(photo),
                  icon: const LineIcon(_removePath, size: 16, color: AppColors.onSolid),
                ),
              ),
            ],
          ),
        if (photos.length < maxInquiryImages)
          Material(
            color: colors.bgNeutralWeak,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: uploading ? null : () => _pick(context),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: inquiryPhotoSize, minHeight: inquiryPhotoSize),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    '${uploading ? '올리는 중' : '사진 넣기'}\n${photos.length}/$maxInquiryImages',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
