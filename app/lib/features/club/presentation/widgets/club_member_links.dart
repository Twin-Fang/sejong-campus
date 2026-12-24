import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';

/// 부원과 운영진이 채팅방과 명단으로 가는 버튼.
class ClubMemberLinks extends StatelessWidget {
  const ClubMemberLinks({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.s8,
    children: [
      for (final (label, path) in const [('채팅방', 'rooms'), ('부원', 'members')])
        Expanded(
          child: AppButton(label: label, neutral: true, onPressed: () => context.push('/clubs/$clubId/$path')),
        ),
    ],
  );
}
