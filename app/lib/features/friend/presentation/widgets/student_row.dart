import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';

const _faceSize = 48.0;

/// 학생 한 줄: 캐릭터, 이름, 학과와 입학 연도, 오른쪽 것([trailing]).
class StudentRow extends StatelessWidget {
  const StudentRow({
    super.key,
    required this.avatar,
    required this.name,
    required this.about,
    this.trailing = const [],
    this.onTap,
  });

  final ProfileFace avatar;
  final String name;
  final String about;
  final List<Widget> trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // 큰 글자에서는 버튼이 이름을 밀어내지 않게 아래로 내린다
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final buttons = Wrap(spacing: AppSpace.s6, runSpacing: AppSpace.s6, children: trailing);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s10),
        child: Row(
          spacing: AppSpace.s12,
          children: [
            AvatarImage(avatar, size: _faceSize),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: textTheme.bodyLarge),
                  if (about.isNotEmpty) Text(keepWords(about), style: textTheme.bodyMedium),
                  if (large && trailing.isNotEmpty) buttons,
                ],
              ),
            ),
            if (!large && trailing.isNotEmpty) buttons,
          ],
        ),
      ),
    );
  }
}
