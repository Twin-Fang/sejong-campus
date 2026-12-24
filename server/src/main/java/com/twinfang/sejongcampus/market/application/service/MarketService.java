package com.twinfang.sejongcampus.market.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.PostCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.PostUpdateRequest;
import com.twinfang.sejongcampus.community.application.service.CommunityPostService;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.market.application.dto.request.MarketItemRequest;
import com.twinfang.sejongcampus.market.application.dto.response.MarketItemResponse;
import com.twinfang.sejongcampus.market.application.dto.response.MarketItemSummaryResponse;
import com.twinfang.sejongcampus.market.core.ItemCategory;
import com.twinfang.sejongcampus.market.core.MarketType;
import com.twinfang.sejongcampus.market.core.SaleStatus;
import com.twinfang.sejongcampus.market.infrastructure.repository.MarketItemRepository;
import com.twinfang.sejongcampus.market.infrastructure.repository.MarketItemRepository.Detail;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

// 판매 글은 커뮤니티 글이라 쓰기 제한과 내 글인지는 커뮤니티가 확인한다
@Service
@RequiredArgsConstructor
@Transactional
public class MarketService {

  private static final Duration MAX_DEADLINE = Duration.ofDays(365);

  private final MarketItemRepository marketItemRepository;
  private final CommunityPostService communityPostService;
  private final CommunityRestrictionService restrictionService;
  private final FileService fileService;

  // 먼저 설치한 앱은 종류를 보내지 않는다. 그 앱에는 책만 보낸다
  @Transactional(readOnly = true)
  public Page<MarketItemSummaryResponse> getItems(List<MarketType> types, ItemCategory category, String query, boolean onSaleOnly,
      UUID memberId, int page, int size) {
    boolean booksOnly = types == null || types.isEmpty();
    String keyword = query == null || query.isBlank() ? null : query.strip();
    return withImages(marketItemRepository.findItems(booksOnly ? List.of(MarketType.USED_GOODS) : types,
        booksOnly ? ItemCategory.BOOK : category, keyword, onSaleOnly, memberId, PageRequest.of(page, size)));
  }

  @Transactional(readOnly = true)
  public Page<MarketItemSummaryResponse> getMine(UUID memberId, int page, int size) {
    return withImages(marketItemRepository.findMine(memberId, PageRequest.of(page, size)));
  }

  @Transactional(readOnly = true)
  public Page<MarketItemSummaryResponse> getJoined(UUID memberId, int page, int size) {
    return withImages(marketItemRepository.findJoined(memberId, PageRequest.of(page, size)));
  }

  private Page<MarketItemSummaryResponse> withImages(Page<MarketItemSummaryResponse> items) {
    Map<UUID, List<FileResponse>> images = fileService.findByTargets(FilePurpose.MARKET_IMAGE,
        items.stream().map(MarketItemSummaryResponse::id).toList());
    return items.map(item -> images.containsKey(item.id()) ? item.withImageUrl(images.get(item.id()).getFirst().url()) : item);
  }

  @Transactional(readOnly = true)
  public MarketItemResponse getItem(UUID id, UUID memberId) {
    Detail detail = findItem(id, memberId);
    List<FileResponse> images = fileService.findByTargets(FilePurpose.MARKET_IMAGE, List.of(id)).getOrDefault(id, List.of());
    return new MarketItemResponse(detail.item(), detail.content(), detail.mine(), images,
        detail.mine() ? marketItemRepository.findParticipants(id) : List.of());
  }

  // 만나서 거래하므로 누구인지 전혀 알 수 없는 익명으로는 올리지 못한다
  public UUID create(UUID memberId, MarketItemRequest request) {
    if (request.authorDisplay() == null || request.authorDisplay() == AuthorDisplay.ANONYMOUS) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    requireUpcoming(request.deadline());
    UUID id = communityPostService.create(memberId, new PostCreateRequest(
        MarketItemRepository.BOARD_ID, request.title(), request.content(), request.authorDisplay(), null));
    marketItemRepository.create(id, request);
    fileService.replace(FilePurpose.MARKET_IMAGE, id, memberId, request.imageIds());
    return id;
  }

  public void update(UUID id, UUID memberId, MarketItemRequest request) {
    MarketItemSummaryResponse saved = requireMine(id, memberId);
    if (request.type() == null && saved.type() != MarketType.USED_GOODS) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "앱을 업데이트하면 이 글을 고칠 수 있어요.");
    }
    if (request.type() != null && request.type() != saved.type()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "종류를 바꾸려면 새 글로 올려 주세요.");
    }
    // 시간이 지난 글도 다른 내용은 고칠 수 있다
    if (!Objects.equals(request.deadline(), saved.deadline())) {
      requireUpcoming(request.deadline());
    }
    communityPostService.update(id, memberId, new PostUpdateRequest(MarketItemRepository.BOARD_ID, request.title(), request.content(), null));
    marketItemRepository.update(id, request);
    // 고치면서 글을 잠갔으므로 지금 센 인원은 더 늘지 않는다
    int participantCount = findItem(id, memberId).item().participantCount();
    if (request.capacity() != null && request.capacity() < participantCount) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "이미 " + participantCount + "명이 모였어요. 인원을 " + participantCount + "명 이상으로 정해 주세요.");
    }
    fileService.replace(FilePurpose.MARKET_IMAGE, id, memberId, request.imageIds());
  }

  public void updateStatus(UUID id, UUID memberId, SaleStatus status) {
    MarketType type = requireMine(id, memberId).type();
    if (status == SaleStatus.RESERVED && type != MarketType.USED_GOODS) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "예약 중은 중고거래에서만 고를 수 있어요.");
    }
    marketItemRepository.updateStatus(id, status);
  }

  // 심부름에 지원하는 것도 참여다. 글을 잠근 뒤에 읽어야 방금 참여한 학생까지 센다
  public void join(UUID id, UUID memberId) {
    restrictionService.requireWritable(memberId);
    marketItemRepository.lock(id);
    Detail detail = findItem(id, memberId);
    if (detail.mine()) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    if (detail.item().type() == MarketType.USED_GOODS) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    if (detail.item().joined()) {
      return;
    }
    if (detail.item().closed()) {
      throw new CustomException(ErrorCode.MARKET_CLOSED);
    }
    marketItemRepository.join(id, memberId);
  }

  // 글이 숨겨지거나 마감돼도 빠질 수 있다. 심부름을 맡은 학생이 빠지면 다시 지원을 받는다
  public void leave(UUID id, UUID memberId) {
    marketItemRepository.leave(id, memberId);
  }

  // 다른 지원자를 고르면 먼저 고른 학생 대신 맡는다
  public void select(UUID id, UUID participantId, UUID memberId) {
    if (requireMine(id, memberId).type() != MarketType.ERRAND) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    marketItemRepository.lock(id);
    if (!marketItemRepository.select(id, participantId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND, "지원을 취소한 학생이에요. 지원한 학생을 다시 확인해 주세요.");
    }
  }

  public void delete(UUID id, UUID memberId) {
    requireMine(id, memberId);
    fileService.deleteAll(FilePurpose.MARKET_IMAGE, id);
    communityPostService.delete(id, memberId);
  }

  private MarketItemSummaryResponse requireMine(UUID id, UUID memberId) {
    Detail detail = findItem(id, memberId);
    if (!detail.mine()) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
    return detail.item();
  }

  private void requireUpcoming(Instant deadline) {
    Instant now = Instant.now();
    if (deadline != null && (deadline.isBefore(now) || deadline.isAfter(now.plus(MAX_DEADLINE)))) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "지금부터 1년 안의 날짜와 시간을 골라 주세요.");
    }
  }

  private Detail findItem(UUID id, UUID memberId) {
    return marketItemRepository.findItem(id, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
