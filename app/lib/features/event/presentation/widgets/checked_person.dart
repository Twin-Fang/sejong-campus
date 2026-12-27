import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/event.dart';
import '../event_labels.dart';

const _faceSize = 64.0;

/// 방금 확인한 사람. 전에 받은 사람이면 붉은 글로 알린다.
class CheckedPerson extends StatelessWidget {
  const CheckedPerson(this.done, {super.key});

  final EventCheckIn done;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final (:alreadyReceived, :person, :received, capacity: _) = done;
    final receivedAt = person.receivedAt;
    return Semantics(
      liveRegion: true,
      child: MergeSemantics(
        child: Row(
          spacing: AppSpace.s16,
          children: [
            AvatarImage(person.avatar, size: _faceSize),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    keepWords(alreadyReceived ? '이미 받았어요' : '확인했어요 · ${person.number}번째'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: alreadyReceived ? colors.fgCritical : colors.fgPositive,
                      fontWeight: AppFont.bold,
                    ),
                  ),
                  Text(person.name, style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
                  Text(
                    keepWords(
                      [
                        if (personAbout(person).isNotEmpty) personAbout(person),
                        if (!alreadyReceived) '$received번째로 받았어요',
                        if (alreadyReceived && receivedAt != null) '${whenText(receivedAt)}에 받았어요',
                      ].join(' · '),
                    ),
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
