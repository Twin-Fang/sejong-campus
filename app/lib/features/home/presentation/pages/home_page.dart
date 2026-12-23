import 'package:flutter/material.dart';

import '../../../notice/presentation/pages/notice_list_page.dart';

/// 홈. 추천과 마감 구역이 생기기 전까지는 공지 목록을 보인다.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => const NoticeListPage();
}
