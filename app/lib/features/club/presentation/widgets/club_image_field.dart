import 'package:flutter/material.dart';

import '../../../showcase/presentation/widgets/image_field.dart';
import '../../../showcase/presentation/widgets/pick_image.dart';
import '../../domain/entities/club.dart';

/// 폼이 들고 있는 이미지 한 장. 올려 둔 [current]나 새로 고른 [picked] 가운데 하나다.
class ClubImageController extends ChangeNotifier {
  ClubImageController(this.current);

  ClubImage? current;
  PickedImage? picked;
  String? _uploadedId;

  void change(PickedImage? image) {
    current = null;
    picked = image;
    _uploadedId = null;
    notifyListeners();
  }

  /// 붙일 파일의 id. 새로 고른 이미지는 [upload]로 올리고, 다시 보내도 한 번만 올린다.
  Future<String?> resolve(Future<String> Function(PickedImage image) upload) async {
    final picked = this.picked;
    return picked == null ? current?.id : _uploadedId ??= await upload(picked);
  }
}

class ClubImageField extends StatelessWidget {
  const ClubImageField({super.key, required this.label, required this.controller});

  final String label;
  final ClubImageController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => ImageField(
            bytes: controller.picked?.bytes,
            url: controller.current?.url,
            onPick: () async {
              final image = await pickImage(context);
              if (image != null && context.mounted) controller.change(image);
            },
            onRemove: () => controller.change(null),
          ),
        ),
      ],
    );
  }
}
