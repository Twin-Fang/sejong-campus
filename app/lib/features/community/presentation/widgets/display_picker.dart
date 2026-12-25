import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/domain/entities/me.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';

const _checkPath = 'M5 12.5l4.5 4.5L19 7.5';

/// 새 글의 이름 표시를 고른다. 다른 학생에게 어떻게 보이는지 함께 보여 준다. 고르지 않고 닫으면 null이다.
Future<AuthorDisplay?> pickDisplay(BuildContext context, {required Me me, required AuthorDisplay selected}) =>
    showAppBottomSheet<AuthorDisplay>(
      context,
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s4,
                  children: [
                    Text(keepWords('이름을 어떻게 보여 줄까요?'), style: textTheme.headlineSmall),
                    Text(keepWords('올린 뒤에는 이름 표시를 바꿀 수 없어요.'), style: textTheme.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s8),
              for (final display in AuthorDisplay.values)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                  selected: display == selected,
                  title: Text(display.label, style: textTheme.titleMedium),
                  subtitle: Text(display.nameOf(me), style: textTheme.bodyMedium),
                  trailing: display == selected ? LineIcon(_checkPath, color: context.colors.fgBrand) : null,
                  onTap: () {
                    AppHaptics.select();
                    Navigator.pop(context, display);
                  },
                ),
            ],
          ),
        );
      },
    );
