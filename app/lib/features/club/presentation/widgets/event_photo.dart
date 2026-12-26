import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../domain/entities/club_event_form.dart';
import '../providers/club_data_providers.dart';

/// 신청에 붙은 송금 캡처나 사진. 누르면 크게 보고 저장한다.
class EventPhoto extends ConsumerWidget {
  const EventPhoto({super.key, required this.photoKey, required this.name, required this.height});

  final EventPhotoKey photoKey;
  final String name;
  final double height;

  // 저장할 때 붙일 형식을 앞 글자로 안다
  static ({String extension, String contentType}) _typeOf(Uint8List bytes) => switch (bytes.firstOrNull) {
    0x89 => (extension: 'png', contentType: 'image/png'),
    0x52 => (extension: 'webp', contentType: 'image/webp'),
    _ => (extension: 'jpg', contentType: 'image/jpeg'),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(eventPhotoProvider(photoKey));
    if (photo.hasError && !photo.isLoading) {
      return SectionFailed('사진을 불러오지 못했어요.', onRetry: () => ref.invalidate(eventPhotoProvider(photoKey)));
    }
    final bytes = photo.value;
    if (bytes == null) {
      return SizedBox(
        width: height * .7,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.bgNeutralWeak,
            borderRadius: BorderRadius.circular(AppRadius.r3),
          ),
        ),
      );
    }
    final (:extension, :contentType) = _typeOf(bytes);
    return Semantics(
      button: true,
      image: true,
      label: '$name 크게 보기',
      child: GestureDetector(
        onTap: () => showImageViewer(context, (name: '$name.$extension', contentType: contentType, bytes: bytes)),
        child: Container(
          constraints: BoxConstraints(maxHeight: height),
          decoration: BoxDecoration(
            border: Border.all(color: context.colors.strokeWeak),
            borderRadius: BorderRadius.circular(AppRadius.r3),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            cacheHeight: (height * MediaQuery.devicePixelRatioOf(context)).round(),
          ),
        ),
      ),
    );
  }
}
