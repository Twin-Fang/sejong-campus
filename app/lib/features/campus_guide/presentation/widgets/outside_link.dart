import 'package:flutter/material.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/widgets/app_button.dart';

/// 바깥 페이지를 여는 글 버튼.
class OutsideLink extends StatelessWidget {
  const OutsideLink({super.key, required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) =>
      AppLinkButton(label: label, arrow: true, onPressed: () => openLink(context, url));
}
