import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../auth/presentation/widgets/avatar_sheet.dart';

const _nextPath = 'M9 6l6 6-6 6';

/// 내 정보의 맨 위. 캐릭터를 누르면 고르고, 옆을 누르면 프로필을 꾸민다.
class ProfileRow extends StatelessWidget {
  const ProfileRow({super.key, required this.me, required this.onOpen});

  final Me me;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final headline = me.introduction?.headline ?? '';
    return Row(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.s20),
          child: Semantics(
            button: true,
            label: '사진이나 캐릭터 바꾸기',
            child: GestureDetector(
              onTap: () => openAvatarSheet(context, loggedIn: true),
              child: AvatarImage(me.avatar, size: AppSize.avatarRow),
            ),
          ),
        ),
        Expanded(
          child: MergeSemantics(
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s12, AppSpace.s12, AppSpace.s20, AppSpace.s12),
                child: Row(
                  spacing: AppSpace.s12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpace.s2,
                        children: [
                          Text(me.name, style: textTheme.titleLarge),
                          Text(
                            headline.isEmpty ? '프로필을 꾸며 보세요' : headline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    LineIcon(_nextPath, size: AppSpace.s20, color: context.colors.fgSubtle),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
