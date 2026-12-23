package com.twinfang.sejongcampus.market.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.PostCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.PostUpdateRequest;
import com.twinfang.sejongcampus.community.application.service.CommunityPostService;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.market.application.dto.request.MarketItemRequest;
import com.twinfang.sejongcampus.market.application.dto.response.MarketItemResponse;
import com.twinfang.sejongcampus.market.application.dto.response.MarketItemSummaryResponse;
import com.twinfang.sejongcampus.market.core.SaleStatus;
import com.twinfang.sejongcampus.market.infrastructure.repository.MarketItemRepository;
import com.twinfang.sejongcampus.market.infrastructure.repository.MarketItemRepository.Detail;
import java.util.List;
import java.util.Map;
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

  private final MarketItemRepository marketItemRepository;
  private final CommunityPostService communityPostService;
  private final FileService fileService;

  @Transactional(readOnly = true)
  public Page<MarketItemSummaryResponse> getItems(String query, boolean onSaleOnly, UUID memberId, int page, int size) {
    String keyword = query == null || query.isBlank() ? null : query.strip();
    Page<MarketItemSummaryResponse> items = marketItemRepository.findItems(keyword, onSaleOnly, memberId, PageRequest.of(page, size));
    Map<UUID, List<FileResponse>> images = fileService.findByTargets(FilePurpose.MARKET_IMAGE,
        items.stream().map(MarketItemSummaryResponse::id).toList());
    return items.map(item -> images.containsKey(item.id()) ? item.withImageUrl(images.get(item.id()).getFirst().url()) : item);
  }

  @Transactional(readOnly = true)
  public MarketItemResponse getItem(UUID id, UUID memberId) {
    Detail detail = findItem(id, memberId);
    List<FileResponse> images = fileService.findByTargets(FilePurpose.MARKET_IMAGE, List.of(id)).getOrDefault(id, List.of());
    return new MarketItemResponse(detail.item(), detail.content(), detail.mine(), images);
  }

  // 만나서 거래하므로 누구인지 전혀 알 수 없는 익명으로는 올리지 못한다
  public UUID create(UUID memberId, MarketItemRequest request) {
    if (request.authorDisplay() == null || request.authorDisplay() == AuthorDisplay.ANONYMOUS) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    UUID id = communityPostService.create(memberId, new PostCreateRequest(
        MarketItemRepository.BOARD_ID, request.title(), request.content(), request.authorDisplay(), null));
    marketItemRepository.create(id, request);
    fileService.replace(FilePurpose.MARKET_IMAGE, id, memberId, request.imageIds());
    return id;
  }

  public void update(UUID id, UUID memberId, MarketItemRequest request) {
    requireMine(id, memberId);
    communityPostService.update(id, memberId, new PostUpdateRequest(MarketItemRepository.BOARD_ID, request.title(), request.content(), null));
    marketItemRepository.update(id, request);
    fileService.replace(FilePurpose.MARKET_IMAGE, id, memberId, request.imageIds());
  }

  public void updateStatus(UUID id, UUID memberId, SaleStatus status) {
    requireMine(id, memberId);
    marketItemRepository.updateStatus(id, status);
  }

  public void delete(UUID id, UUID memberId) {
    requireMine(id, memberId);
    fileService.deleteAll(FilePurpose.MARKET_IMAGE, id);
    communityPostService.delete(id, memberId);
  }

  private void requireMine(UUID id, UUID memberId) {
    if (!findItem(id, memberId).mine()) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
  }

  private Detail findItem(UUID id, UUID memberId) {
    return marketItemRepository.findItem(id, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
