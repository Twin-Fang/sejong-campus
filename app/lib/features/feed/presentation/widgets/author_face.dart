import 'package:flutter/material.dart';

import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../official/presentation/widgets/official_logo.dart';
import '../../domain/entities/feed_member.dart';

/// 올린 학생의 캐릭터나 단체의 로고.
class AuthorFace extends StatelessWidget {
  const AuthorFace(this.author, {super.key, required this.size});

  final FeedMember author;
  final double size;

  @override
  Widget build(BuildContext context) => switch (author.official) {
    (:final logoUrl) => OfficialLogo(name: author.name, url: logoUrl, size: size),
    null => AvatarImage(author.avatar, size: size),
  };
}

/// 올린 이름. 단체면 공식 표시를 붙인다.
class AuthorName extends StatelessWidget {
  const AuthorName(this.author, {super.key, this.style});

  final FeedMember author;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => author.official == null
      ? Text(author.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)
      : OfficialName(author.name, style: style);
}
