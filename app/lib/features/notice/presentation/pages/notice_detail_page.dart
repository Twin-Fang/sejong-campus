import 'package:flutter/material.dart';

import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';

class NoticeDetailPage extends StatelessWidget {
  const NoticeDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => const BackScaffold(body: MessageView(message: '공지 상세 화면을 준비하고 있어요.'));
}
