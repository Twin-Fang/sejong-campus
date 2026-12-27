package com.twinfang.sejongcampus.feed.application.dto.response;

import com.twinfang.sejongcampus.friend.core.FriendRelation;
import com.twinfang.sejongcampus.member.core.Introduction;
import java.util.List;

/** introduction은 프로필을 공개한 학생과 나에게만 있고, interests는 그때가 아니면 비어 있다. hasStory는 지금 볼 수 있는 스토리가 있는지다 */
public record FeedProfileResponse(FeedMemberResponse member, boolean mine, FriendRelation relation, Introduction introduction, List<String> interests,
    int postCount, boolean hasStory, boolean storySeen) {
}
