import 'package:flutter/material.dart';

import '../../../../core/widgets/message_view.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key, this.question});

  /// 주소의 ?q= 값. 다른 화면에서 질문을 들고 왔을 때 있다.
  final String? question;

  @override
  Widget build(BuildContext context) => const MessageView(message: '질문 화면을 준비하고 있어요.');
}
