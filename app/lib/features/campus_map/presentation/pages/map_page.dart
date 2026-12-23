import 'package:flutter/material.dart';

import '../../../../core/widgets/message_view.dart';

class MapPage extends StatelessWidget {
  const MapPage({super.key, this.building});

  /// 주소의 ?building= 값(건물 이름). 공지 상세의 "지도에서 보기"로 왔을 때 있다.
  final String? building;

  @override
  Widget build(BuildContext context) => const MessageView(message: '관심 지도 화면을 준비하고 있어요.');
}
