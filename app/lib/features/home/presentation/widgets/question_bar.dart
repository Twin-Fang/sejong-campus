import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/presentation/ask_login.dart';

/// 홈 아래에 붙은 질문창. 적어 보내면 질문 화면으로 가고, 로그인 전이면 로그인한 뒤에 이어서 묻는다.
class QuestionBar extends ConsumerStatefulWidget {
  const QuestionBar({super.key});

  @override
  ConsumerState<QuestionBar> createState() => _QuestionBarState();
}

class _QuestionBarState extends ConsumerState<QuestionBar> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _ask() {
    final question = _controller.text.trim();
    if (question.isEmpty) return;
    final location = Uri(path: '/search', queryParameters: {'q': question}).toString();
    FocusScope.of(context).unfocus();
    final router = GoRouter.of(context);
    void send() {
      if (mounted) _controller.clear();
      router.go(location);
    }

    if (ref.read(sessionTokenProvider) != null) return send();
    askLogin(context, title: '로그인하고 답을 받아 보세요', message: '적은 질문은 그대로 두었다가 로그인하면 바로 물어볼게요.', onLoggedIn: send);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s8, AppSpace.s8),
      child: Row(
        children: [
          Expanded(
            child: AppTextField(
              controller: _controller,
              hint: '교내 정보를 물어보세요',
              maxLength: 300,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _ask(),
            ),
          ),
          IconButton(
            tooltip: '물어보기',
            onPressed: _ask,
            icon: LineIcon('M5 12h14M13 6l6 6-6 6', color: context.colors.fgBrand),
          ),
        ],
      ),
    );
  }
}
