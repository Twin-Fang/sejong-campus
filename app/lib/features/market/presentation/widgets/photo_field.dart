import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/pick_photos.dart';
import '../../domain/entities/market_item.dart';
import '../market_look.dart';

/// 글 하나에 붙일 수 있는 사진 수. 서버(FilePurpose.MARKET_IMAGE)와 같다.
const maxMarketImages = 5;

// 빼기 단추가 사진 모서리에 걸치도록 위와 오른쪽을 비운다
const _edge = 8.0;
const _cameraPath =
    'M8.5 7 10 4.5h4L15.5 7H19a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V8a1 1 0 0 1 1-1ZM12 9.5a3.2 3.2 0 1 0 0 6.4a3.2 3.2 0 1 0 0-6.4';
const _removePath = 'M7 7l10 10M17 7L7 17';

/// 사진 넣기 칸과 올린 사진들.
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
      final files = await pickPhotos();
      if (files.isNotEmpty) onPicked(files);
    } on PlatformException {
      if (context.mounted) showErrorNotice(context, '사진을 가져오지 못했어요. 다시 골라 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpace.s4,
    children: [
      if (images.length < maxMarketImages)
        Padding(
          padding: const EdgeInsets.only(top: _edge, right: _edge),
          child: _add(context),
        ),
      for (final (index, image) in images.indexed) _photo(context, index, image),
    ],
  );

  Widget _add(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(MarketSize.uploadRadius);
    return Semantics(
      button: true,
      label: '사진 넣기, $maxMarketImages장 중 ${images.length}장',
      excludeSemantics: true,
      onTap: uploading ? null : () => _pick(context),
      child: InkWell(
        borderRadius: radius,
        onTap: uploading ? null : () => _pick(context),
        child: Container(
          constraints: const BoxConstraints(minWidth: MarketSize.upload, minHeight: MarketSize.upload),
          padding: const EdgeInsets.all(AppSpace.s4),
          decoration: BoxDecoration(
            border: Border.all(color: colors.strokeWeak),
            borderRadius: radius,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LineIcon(_cameraPath, size: 26, color: colors.fgSubtle),
              Text(
                uploading ? '올리는 중' : '${images.length}/$maxMarketImages',
                style: MarketText.number.copyWith(color: colors.fgSubtle, fontWeight: AppFont.regular, height: 16 / 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photo(BuildContext context, int index, MarketImage image) => SizedBox.square(
    dimension: MarketSize.upload + _edge,
    child: Stack(
      children: [
        Positioned(
          left: 0,
          bottom: 0,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(MarketSize.uploadRadius),
            child: Image.network(
              image.url,
              width: MarketSize.upload,
              height: MarketSize.upload,
              fit: BoxFit.cover,
              semanticLabel: '올린 사진 ${index + 1}',
              errorBuilder: (_, _, _) => SizedBox.square(
                dimension: MarketSize.upload,
                child: ColoredBox(color: context.colors.bgNeutralWeak),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: Semantics(
            button: true,
            label: '사진 ${index + 1} 빼기',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onRemove(image),
              child: const SizedBox.square(
                dimension: MarketSize.touch,
                child: Align(
                  alignment: Alignment.topRight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: Colors.black, shape: BoxShape.circle),
                    child: Padding(
                      padding: EdgeInsets.all(3),
                      child: LineIcon(_removePath, size: 14, color: AppColors.onSolid),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
