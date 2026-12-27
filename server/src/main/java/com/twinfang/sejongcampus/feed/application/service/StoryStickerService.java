package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.feed.application.dto.request.StoryStickerRequest;
import com.twinfang.sejongcampus.feed.application.dto.response.StickerAnswerResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryStickerResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryStickerResponse.Result;
import com.twinfang.sejongcampus.feed.application.service.FeedNotifier.StickerAnswered;
import com.twinfang.sejongcampus.feed.application.service.FeedNotifier.StoryMentioned;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.core.StickerType;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository.Author;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryStickerRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryStickerRepository.StickerRow;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryStickerRepository.Tally;
import com.twinfang.sejongcampus.friend.infrastructure.repository.FriendRepository;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 스토리의 눌러서 답하는 스티커 */
@Service
@RequiredArgsConstructor
@Transactional
public class StoryStickerService {

  private static final int MAX_WRITTEN_ANSWERS = 5;

  private final StoryStickerRepository stickerRepository;
  private final FeedTargetRepository targetRepository;
  private final FriendRepository friendRepository;
  private final FeedAccess access;
  private final CommunityRestrictionService restrictionService;
  private final ApplicationEventPublisher eventPublisher;

  /** accountId가 있으면 단체의 스토리다. 단체에는 친구가 없어서 언급하지 못한다 */
  void create(UUID storyId, UUID memberId, UUID accountId, List<StoryStickerRequest> stickers) {
    if (stickers.isEmpty()) {
      return;
    }
    Map<StickerType, Long> counts = stickers.stream().collect(Collectors.groupingBy(StoryStickerRequest::type, Collectors.counting()));
    if (counts.entrySet().stream().anyMatch(entry -> entry.getValue() > entry.getKey().getLimit())) {
      throw new CustomException(ErrorCode.INVALID_STICKER, "언급은 10개, 링크는 3개, 나머지 스티커는 하나씩 얹을 수 있어요.");
    }
    stickers.forEach(this::requireComplete);
    List<UUID> mentioned = stickers.stream().map(StoryStickerRequest::memberId).filter(id -> id != null).toList();
    if (!mentioned.isEmpty()) {
      requireFriends(memberId, accountId, mentioned);
      eventPublisher.publishEvent(new StoryMentioned(storyId, memberId));
    }
    stickerRepository.create(storyId, stickers);
  }

  /** 스토리마다 스티커와 내 답. 설문과 이모지 막대의 결과는 답한 뒤에, 질문에 답한 수는 올린 학생에게만 준다 */
  Map<UUID, List<StoryStickerResponse>> findByStories(Collection<UUID> storyIds, Collection<UUID> mineIds, UUID viewerId) {
    List<StickerRow> rows = stickerRepository.find(storyIds, viewerId);
    Map<UUID, List<Tally>> tallies = stickerRepository.tally(rows.stream().map(row -> row.sticker().id()).toList(), viewerId).stream()
        .collect(Collectors.groupingBy(Tally::stickerId));
    return rows.stream().collect(Collectors.groupingBy(StickerRow::storyId, Collectors.mapping(
        row -> withAnswers(row.sticker(), tallies.getOrDefault(row.sticker().id(), List.of()), mineIds.contains(row.storyId())), Collectors.toList())));
  }

  /** 공감, 설문, 이모지 막대에 답한다. 설문만 바꿀 수 있고, 이모지 막대는 한 번만 답한다 */
  public StoryStickerResponse vote(UUID storyId, UUID stickerId, UUID memberId, Integer value) {
    Author author = access.requireOthers(FeedTarget.STORY, storyId, memberId);
    restrictionService.requireWritable(memberId);
    StoryStickerResponse sticker = requireSticker(storyId, stickerId, memberId);
    if (!sticker.type().isVoted() || (value == null) != (sticker.type() == StickerType.REACTION)
        || sticker.type() == StickerType.POLL && value >= sticker.options().size()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    if (sticker.type() == StickerType.SLIDER) {
      if (!stickerRepository.voteOnce(stickerId, memberId, value)) {
        throw new CustomException(ErrorCode.STICKER_ALREADY_ANSWERED);
      }
      notifyAnswer(storyId, sticker, author);
    } else if (stickerRepository.vote(stickerId, memberId, value)) {
      notifyAnswer(storyId, sticker, author);
    }
    return requireSticker(storyId, stickerId, memberId);
  }

  /** 공감만 취소할 수 있다 */
  public StoryStickerResponse cancelReaction(UUID storyId, UUID stickerId, UUID memberId) {
    access.requireOthers(FeedTarget.STORY, storyId, memberId);
    if (requireSticker(storyId, stickerId, memberId).type() != StickerType.REACTION) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    stickerRepository.cancelVote(stickerId, memberId);
    return requireSticker(storyId, stickerId, memberId);
  }

  public void write(UUID storyId, UUID stickerId, UUID memberId, String content) {
    Author author = access.requireOthers(FeedTarget.STORY, storyId, memberId);
    restrictionService.requireWritable(memberId);
    StoryStickerResponse sticker = requireSticker(storyId, stickerId, memberId);
    if (sticker.type() != StickerType.QUESTION) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    if (!stickerRepository.write(stickerId, memberId, content.strip(), MAX_WRITTEN_ANSWERS)) {
      throw new CustomException(ErrorCode.STICKER_ANSWER_LIMIT);
    }
    notifyAnswer(storyId, sticker, author);
  }

  @Transactional(readOnly = true)
  public List<StickerAnswerResponse> getAnswers(UUID storyId, UUID stickerId, UUID memberId) {
    access.requireMine(FeedTarget.STORY, storyId, memberId);
    requireSticker(storyId, stickerId, memberId);
    return stickerRepository.findAnswers(stickerId, memberId);
  }

  /** 질문의 답은 스토리를 올린 쪽에게만 보이므로 볼 수 있으면 지울 수 있다. 설문처럼 고른 답은 지우지 않는다 */
  public void deleteAnswer(UUID answerId, UUID memberId) {
    access.requireVisible(FeedTarget.STORY_ANSWER, answerId, memberId);
    targetRepository.delete(FeedTarget.STORY_ANSWER, answerId, memberId);
  }

  public void removeMention(UUID storyId, UUID stickerId, UUID memberId) {
    if (!stickerRepository.deleteMention(storyId, stickerId, memberId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  private StoryStickerResponse requireSticker(UUID storyId, UUID stickerId, UUID memberId) {
    return findByStories(List.of(storyId), List.of(), memberId).getOrDefault(storyId, List.of()).stream()
        .filter(sticker -> sticker.id().equals(stickerId)).findFirst().orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  // 단체의 스토리는 하트처럼 알리지 않는다
  private void notifyAnswer(UUID storyId, StoryStickerResponse sticker, Author author) {
    if (author.accountId() == null) {
      eventPublisher.publishEvent(new StickerAnswered(storyId, sticker.id(), sticker.type(), author.memberId()));
    }
  }

  private StoryStickerResponse withAnswers(StoryStickerResponse sticker, List<Tally> tallies, boolean mine) {
    Tally answered = tallies.stream().filter(Tally::mine).findFirst().orElse(null);
    boolean shown = switch (sticker.type()) {
      case MENTION, LINK -> false;
      case REACTION -> true;
      case QUESTION -> mine;
      case POLL, SLIDER -> mine || answered != null;
    };
    return sticker.withAnswers(answered != null, answered == null ? null : answered.value(), shown ? toResult(sticker, tallies) : null);
  }

  private Result toResult(StoryStickerResponse sticker, List<Tally> tallies) {
    int count = tallies.stream().mapToInt(Tally::count).sum();
    List<Integer> optionCounts = IntStream.range(0, sticker.options().size())
        .mapToObj(option -> tallies.stream().filter(tally -> tally.value() == option).mapToInt(Tally::count).sum()).toList();
    Double average = sticker.type() != StickerType.SLIDER || count == 0 ? null
        : Math.round(tallies.stream().mapToDouble(tally -> tally.value() * tally.count()).sum() * 10 / count) / 10.0;
    return new Result(count, optionCounts, average);
  }

  private void requireComplete(StoryStickerRequest sticker) {
    String problem = switch (sticker.type()) {
      case MENTION -> sticker.memberId() == null ? "언급할 친구를 골라 주세요." : null;
      case LINK -> sticker.url() == null ? "링크의 주소를 적어 주세요." : null;
      case POLL -> sticker.options().size() < 2 || sticker.options().size() > 4 ? "설문의 보기는 2개부터 4개까지 넣을 수 있어요." : null;
      case QUESTION -> sticker.text().isEmpty() ? "질문을 적어 주세요." : null;
      case REACTION, SLIDER -> isEmoji(sticker.emoji()) ? null : "이모지를 하나 골라 주세요.";
    };
    if (problem != null) {
      throw new CustomException(ErrorCode.INVALID_STICKER, problem);
    }
  }

  private void requireFriends(UUID memberId, UUID accountId, List<UUID> mentioned) {
    if (accountId != null) {
      throw new CustomException(ErrorCode.INVALID_STICKER, "단체의 스토리에서는 친구를 언급할 수 없어요.");
    }
    if (mentioned.stream().distinct().count() < mentioned.size()) {
      throw new CustomException(ErrorCode.INVALID_STICKER, "같은 친구는 한 번만 언급할 수 있어요.");
    }
    if (!friendRepository.findFriendIds(memberId).containsAll(mentioned)) {
      throw new CustomException(ErrorCode.INVALID_STICKER, "친구만 언급할 수 있어요.");
    }
  }

  // 여러 글자를 이은 이모지(가족, 국기, 피부색)도 하나로 센다
  private boolean isEmoji(String emoji) {
    return emoji != null && emoji.matches("\\X")
        && emoji.codePoints().anyMatch(it -> Character.isEmojiPresentation(it) || Character.isExtendedPictographic(it) || it == 0x20E3);
  }
}
