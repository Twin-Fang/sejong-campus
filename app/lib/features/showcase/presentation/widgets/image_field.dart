import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import 'showcase_poster.dart';

/// 포스터 이미지 한 장. 새로 고른 [bytes]나 올려 둔 [url]을 미리 보인다.
class ImageField extends StatelessWidget {
  const ImageField({super.key, required this.bytes, required this.url, required this.onPick, required this.onRemove});

  final Uint8List? bytes;
  final String? url;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final bytes = this.bytes, url = this.url;
    final image = bytes != null ? MemoryImage(bytes) : (url != null ? NetworkImage(url) as ImageProvider : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        if (image != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.r4),
            child: AspectRatio(
              aspectRatio: posterImageRatio,
              child: Image(
                image: image,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(child: Text('이미지를 보여 드리지 못했어요')),
              ),
            ),
          ),
        AppButton(label: image == null ? '이미지 고르기' : '이미지 바꾸기', neutral: true, onPressed: onPick),
        if (image != null)
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(label: '이미지 빼기', onPressed: onRemove),
          )
        else
          Text('JPG, PNG, WebP 이미지를 5MB까지 올릴 수 있어요.', style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
