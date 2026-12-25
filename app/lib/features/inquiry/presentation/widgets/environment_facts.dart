import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/inquiry.dart';

/// 오류 제보에 함께 보내는 정보. 여기에 보이는 것만 보낸다.
class EnvironmentFacts extends StatelessWidget {
  const EnvironmentFacts(this.environment, {super.key});

  final InquiryEnvironment environment;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final facts = [('앱 버전', environment.client), ('기기 종류', environment.device), ('보던 화면', environment.screen)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('함께 보내는 정보', style: textTheme.titleMedium?.copyWith(fontWeight: AppFont.bold)),
        Text('오류를 찾는 데만 써요.', style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s4),
        for (final (name, value) in facts)
          if (value != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
              child: Row(
                spacing: AppSpace.s16,
                children: [
                  Text(name, style: textTheme.bodyMedium),
                  Expanded(
                    child: Text(value, textAlign: TextAlign.end, style: textTheme.labelLarge),
                  ),
                ],
              ),
            ),
            const Divider(),
          ],
      ],
    );
  }
}
