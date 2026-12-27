import 'dart:typed_data';

import 'package:flutter/material.dart';

/// 이보다 넓은 사진은 채우면 많이 잘려서 통째로 보인다.
const _widest = .85;

/// 스토리의 사진. 세로 사진은 화면을 채우고, 가로 사진은 가운데에 통째로 둔다.
class StoryPicture extends StatefulWidget {
  const StoryPicture(this.bytes, {super.key});

  final Uint8List bytes;

  @override
  State<StoryPicture> createState() => _StoryPictureState();
}

class _StoryPictureState extends State<StoryPicture> {
  late final _image = MemoryImage(widget.bytes);
  late final ImageStream _stream;
  late final _listener = ImageStreamListener((info, _) {
    final isWide = info.image.width / info.image.height > _widest;
    info.dispose();
    if (mounted) setState(() => _isWide = isWide);
  }, onError: (_, _) {});

  /// 크기를 알기 전에는 null이다.
  bool? _isWide;

  @override
  void initState() {
    super.initState();
    _stream = _image.resolve(ImageConfiguration.empty)..addListener(_listener);
  }

  @override
  void dispose() {
    _stream.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: _isWide == null
        ? null
        : Image(
            image: _image,
            fit: _isWide! ? BoxFit.contain : BoxFit.cover,
            gaplessPlayback: true,
            excludeFromSemantics: true,
          ),
  );
}
