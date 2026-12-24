import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 작성자 이름. 프로필을 공개한 학생이면 밑줄이 있고, 누르면 프로필이 열린다.
class AuthorName extends StatelessWidget {
  const AuthorName(this.name, {super.key, required this.profileId, required this.style});

  final String name;
  final String? profileId;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final id = profileId;
    if (id == null) return Text(name, style: style);
    return Semantics(
      link: true,
      child: InkWell(
        onTap: () => context.push('/members/$id'),
        child: Text(name, style: style?.copyWith(decoration: TextDecoration.underline)),
      ),
    );
  }
}
