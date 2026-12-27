import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';

// 웹(web/app/(app)/promotions/rules/page.tsx)과 같은 글이다
const _rules = [
  ('여는 곳', '세종캠퍼스가 열어요. Apple과 Google은 이 이벤트를 후원하지 않고 어떤 방식으로도 관여하지 않아요.'),
  ('참여', '세종캠퍼스에 가입한 학생이면 돈이나 크레딧을 쓰지 않고 참여할 수 있어요. 한 사람이 이벤트마다 한 번이에요.'),
  ('추첨', '발표하는 때에 서버가 응모한 학생 가운데 무작위로 뽑아요. 세종캠퍼스를 만드는 사람도 응모할 수 있지만 당첨자를 고를 수는 없어요.'),
  ('선착순', '서버에 먼저 닿은 순서로 준비한 수만큼 줘요. 준비한 경품이 모두 나가면 끝나요.'),
  ('받는 기한', '이벤트 화면에 적힌 때까지 받아 주세요. 추첨은 기한이 지나거나 받지 않겠다고 한 경품을 남은 응모자 가운데 다시 뽑을 수 있어요. 다시 뽑은 경품과 까닭은 이벤트 화면에 남겨요.'),
  ('받은 학생', '입학 연도와 학과, 가운데를 가린 이름을 이벤트 화면에서 보여 줘요. 이름은 첫 글자와 끝 글자만, 두 글자 이름은 첫 글자만 보여요.'),
  ('세금', '비싼 경품은 세금 신고에 필요한 정보를 따로 물어볼 수 있어요.'),
  ('개인정보', '실물 경품을 보내려고 받은 연락처와 주소는 보낸 뒤 바로 지워요. 응모한 기록은 받는 기한이 지나고 90일 뒤에 지워요.'),
];

/// 이벤트의 공식 규칙. App Store 심사 지침 5.3.2에 따라 앱 안에 둔다.
class PromotionRulesPage extends StatelessWidget {
  const PromotionRulesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return BackScaffold(
      title: '공식 규칙',
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
        itemCount: _rules.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (_, index) {
          final (name, text) = _rules[index];
          return MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s4,
                children: [
                  Text(name, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                  Text(
                    keepWords(text),
                    style: textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted, fontWeight: AppFont.regular),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
