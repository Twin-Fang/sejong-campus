import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../feed/presentation/photo_tools.dart';
import '../../../feed/presentation/widgets/crop_view.dart';

/// 프로필에 쓸 사진을 정사각형으로 맞춘다. 닫으면 null이다.
Future<PhotoDraft?> cropProfilePhoto(BuildContext context, PhotoDraft photo) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<PhotoDraft>(fullscreenDialog: true, builder: (_) => _PhotoCropPage(photo)));

class _PhotoCropPage extends StatefulWidget {
  const _PhotoCropPage(this.photo);

  final PhotoDraft photo;

  @override
  State<_PhotoCropPage> createState() => _PhotoCropPageState();
}

class _PhotoCropPageState extends State<_PhotoCropPage> {
  late PhotoDraft _photo = widget.photo;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: AppColors.onSolid,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      leading: const CloseButton(),
      title: const Text('사진을 맞춰 주세요', style: TextStyle(color: AppColors.onSolid)),
    ),
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (_, box) {
                final side = box.biggest.shortestSide;
                return Center(
                  child: CropView(
                    key: ValueKey(side),
                    photo: _photo,
                    size: Size.square(side),
                    onCrop: (crop) => _photo = _photo.withCrop(crop),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: AppButton(label: '이 사진 쓰기', onPressed: () => Navigator.pop(context, _photo)),
          ),
        ],
      ),
    ),
  );
}
