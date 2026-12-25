import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../domain/entities/introduction.dart';

/// 프로필의 맨 위: 캐릭터([avatar]), 이름, 학번과 학과, 한 줄 소개.
class ProfileTop extends StatelessWidget {
  const ProfileTop({super.key, required this.avatar, required this.name, required this.about, this.headline = ''});

  final Widget avatar;
  final String name;
  final String about;
  final String headline;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget text(String value, TextStyle? style) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      child: Text(keepWords(value), textAlign: TextAlign.center, style: style),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: avatar),
        const SizedBox(height: AppSpace.s16),
        text(name, textTheme.headlineMedium),
        text(about, textTheme.bodyMedium),
        if (headline.isNotEmpty) ...[const SizedBox(height: AppSpace.s12), text(headline, textTheme.titleLarge)],
      ],
    );
  }
}

/// 한 줄 소개 아래의 링크, 자기소개, 관심 분야.
class ProfileDetails extends StatelessWidget {
  const ProfileDetails({super.key, required this.introduction, required this.interests});

  final Introduction introduction;
  final List<String> interests;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget text(String value) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      child: Text(keepWords(value), style: textTheme.bodyLarge),
    );
    Widget heading(String value) => Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, AppSpace.s4),
      child: Semantics(header: true, child: Text(value, style: textTheme.bodyMedium)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (introduction.links.isNotEmpty) heading('링크'),
        for (final MapEntry(key: link, value: url) in introduction.links.entries)
          AppRow(label: link.label, onTap: () => openLink(context, url)),
        if (introduction.about.isNotEmpty) ...[heading('자기소개'), text(introduction.about)],
        if (interests.isNotEmpty) ...[heading('관심 분야'), text(interests.join(' · '))],
      ],
    );
  }
}
