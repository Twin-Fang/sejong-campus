import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/market_item.dart';

/// 글 하나에 붙일 수 있는 사진 수. 서버(FilePurpose.MARKET_IMAGE)와 같다.
const maxMarketImages = 5;

const _tileSize = 88.0;
const _removePath = 'M7 7l10 10M17 7L7 17';

/// 고른 사진. 서버는 JPG, PNG, WEBP만 5MB까지 받는다.
/// iOS는 HEIC를 JPG로 바꿔 받고, Android는 다시 압축해 크기를 줄인다.
Future<List<PlatformFile>> pickMarketImages() {
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  return FilePicker.pickFiles(
    type: FileType.image,
    // ponytail: iOS의 큰 원본은 5MB를 넘을 수 있고 그때는 서버가 까닭을 알려 준다. 잦으면 올리기 전에 줄인다
    compressionQuality: ios ? 0 : 80,
    darwinOptions: ios
        ? const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.compatible)
        : const DarwinOptions(),
  );
}

/// 올린 사진들과 사진 넣기 칸.
class PhotoField extends StatelessWidget {
  const PhotoField({
    super.key,
    required this.images,
    required this.uploading,
    required this.onPicked,
    required this.onRemove,
  });

  final List<MarketImage> images;
  final bool uploading;
  final ValueChanged<List<PlatformFile>> onPicked;
  final ValueChanged<MarketImage> onRemove;

  Future<void> _pick(BuildContext context) async {
    try {
      final files = await pickMarketImages();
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
        for (final (index, image) in images.indexed)
          Stack(
            children: [
              ClipRRect(
                borderRadius: radius,
                child: Image.network(
                  image.url,
                  width: _tileSize,
                  height: _tileSize,
                  fit: BoxFit.cover,
                  semanticLabel: '올린 사진 ${index + 1}',
                  errorBuilder: (_, _, _) => SizedBox.square(
                    dimension: _tileSize,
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
                  onPressed: () => onRemove(image),
                  icon: const LineIcon(_removePath, size: 16, color: AppColors.onSolid),
                ),
              ),
            ],
          ),
        if (images.length < maxMarketImages)
          Material(
            color: colors.bgNeutralWeak,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: uploading ? null : () => _pick(context),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: _tileSize, minHeight: _tileSize),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    '${uploading ? '올리는 중' : '사진 넣기'}\n${images.length}/$maxMarketImages',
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
