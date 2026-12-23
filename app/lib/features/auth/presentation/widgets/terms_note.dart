import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/links/site_pages.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/notice_snack_bar.dart';

/// 로그인하면 약관과 방침에 동의하게 된다는 안내. 밑줄 친 이름을 누르면 페이지가 열린다.
class TermsNote extends StatefulWidget {
  const TermsNote({super.key});

  @override
  State<TermsNote> createState() => _TermsNoteState();
}

class _TermsNoteState extends State<TermsNote> {
  late final _terms = TapGestureRecognizer()..onTap = () => _open(termsUrl);
  late final _privacy = TapGestureRecognizer()..onTap = () => _open(privacyUrl);

  Future<void> _open(String url) async {
    if (!await openWebLink(url) && mounted) showNotice(context, '페이지를 열지 못했어요');
  }

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    TextSpan link(String name, TapGestureRecognizer tap) => TextSpan(
      text: keepWords(name),
      recognizer: tap,
      style: TextStyle(color: context.colors.fgNeutral, decoration: TextDecoration.underline),
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: keepWords('로그인하면 ')),
          link('이용약관', _terms),
          TextSpan(text: keepWords('과 ')),
          link('개인정보처리방침', _privacy),
          TextSpan(text: keepWords('에 동의하게 돼요.')),
        ],
      ),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }
}
