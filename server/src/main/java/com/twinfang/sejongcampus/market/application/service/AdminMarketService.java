package com.twinfang.sejongcampus.market.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.chat.application.service.AdminChatService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.AdminCommunityService;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.core.ReportAction;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.market.application.dto.response.AdminMarketDetailResponse;
import com.twinfang.sejongcampus.market.application.dto.response.AdminMarketItemResponse;
import com.twinfang.sejongcampus.market.core.MarketType;
import com.twinfang.sejongcampus.market.core.AdminMarketState;
import com.twinfang.sejongcampus.market.infrastructure.repository.AdminMarketRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminMarketService {

  private final AdminMarketRepository marketRepository;
  private final AdminCommunityService communityService;
  private final AdminChatService chatService;
  private final AdminActionRepository adminActionRepository;
  private final FileService fileService;

  @Transactional(readOnly = true)
  public Page<AdminMarketItemResponse> search(String query, MarketType type, AdminMarketState state, boolean prohibitedOnly, int page, int size) {
    return marketRepository.search(query.strip(), type, state, prohibitedOnly, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public AdminMarketDetailResponse getItem(UUID id) {
    AdminMarketItemResponse post = requireItem(id);
    return new AdminMarketDetailResponse(post, marketRepository.findContent(id),
        fileService.findByTargets(FilePurpose.MARKET_IMAGE, List.of(id)).getOrDefault(id, List.of()),
        marketRepository.findParticipants(id), marketRepository.findReports(id), chatService.getRoomsOf(id));
  }

  // 커뮤니티 신고를 처리할 때와 같은 일을 한다. 처리 전인 신고가 있으면 함께 처리한 것이 된다
  public void setHidden(UUID id, boolean hidden, String adminName) {
    AdminMarketItemResponse post = requireItem(id);
    communityService.handleReport(CommunityTarget.POST, id, hidden ? ReportAction.HIDE : ReportAction.RESTORE, adminName);
    adminActionRepository.insert(adminName, hidden ? AdminActionType.MARKET_HIDE : AdminActionType.MARKET_RESTORE,
        post.studentId(), post.item().title());
  }

  private AdminMarketItemResponse requireItem(UUID id) {
    return marketRepository.findItem(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
