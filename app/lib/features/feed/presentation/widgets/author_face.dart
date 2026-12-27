import 'package:flutter/material.dart';

import '../../../../core/widgets/line_icon.dart';
import '../../../official/presentation/widgets/official_logo.dart';
import '../../domain/entities/feed_member.dart';
import '../../domain/entities/feed_post.dart';
import '../feed_labels.dart';
import '../feed_tone.dart';
import 'story_ring.dart';

/// 올린 학생의 캐릭터나 단체의 로고.
class AuthorFace extends StatelessWidget {
  const AuthorFace(this.author, {super.key, required this.size});

  final FeedMember author;
  final double size;

  @override
  Widget build(BuildContext context) => RoundFace(author.avatar, size: size, logo: logoOf(author));
}

/// 단체면 로고를 그린다. 학생이면 null이다.
Widget Function(double size)? logoOf(FeedMember author) => switch (author.official) {
  (:final logoUrl) => (size) => OfficialLogo(name: author.name, url: logoUrl, size: size),
  null => null,
};

/// 올린 이름. 단체면 공식 표시를 붙인다.
class AuthorName extends StatelessWidget {
  const AuthorName(this.author, {super.key, this.style});

  final FeedMember author;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => author.official == null
      ? Text(author.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)
      : OfficialName(author.name, style: style, markSize: 14);
}

/// 친구에게만 보인다는 표시.
class FriendsOnly extends StatelessWidget {
  const FriendsOnly({super.key, this.color = FeedTone.sub});

  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 3,
    children: [
      LineIcon(peoplePath, size: 14, color: color, strokeWidth: 2.2),
      Flexible(child: Text(FeedAudience.friends.label, style: FeedText.s12.tint(color))),
    ],
  );
}
