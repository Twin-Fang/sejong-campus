package com.twinfang.sejongcampus.gather.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.chat.application.service.AdminChatService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.AdminCommunityService;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.core.ReportAction;
import com.twinfang.sejongcampus.gather.application.dto.response.AdminGatherDetailResponse;
import com.twinfang.sejongcampus.gather.application.dto.response.AdminGatherItemResponse;
import com.twinfang.sejongcampus.gather.core.GatherType;
import com.twinfang.sejongcampus.gather.infrastructure.repository.AdminGatherRepository;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository;
import com.twinfang.sejongcampus.market.core.AdminMarketState;
import com.twinfang.sejongcampus.market.infrastructure.repository.AdminMarketRepository;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminGatherService {

  private final AdminGatherRepository adminGatherRepository;
  private final GatherRepository gatherRepository;
  private final AdminMarketRepository adminMarketRepository;
  private final GatherService gatherService;
  private final AdminCommunityService communityService;
  private final AdminChatService chatService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public Page<AdminGatherItemResponse> search(String query, GatherType type, AdminMarketState state, boolean reportedOnly, int page, int size) {
    return adminGatherRepository.search(query.strip(), type, state, reportedOnly, PageRequest.of(page, size));
  }

  // 글 내용과 신고는 장터와 같은 커뮤니티 표에 있다
  @Transactional(readOnly = true)
  public AdminGatherDetailResponse getItem(UUID id) {
    return new AdminGatherDetailResponse(requireItem(id), adminMarketRepository.findContent(id), adminGatherRepository.findParticipants(id),
        adminGatherRepository.findRemovals(id), adminMarketRepository.findReports(id), chatService.getRoomsOf(id),
        adminGatherRepository.findActions(id));
  }

  // 커뮤니티 신고를 처리할 때와 같은 일을 하고 관리 기록도 거기서 남긴다. 처리 전인 신고가 있으면 함께 처리한 것이 된다
  public void setHidden(UUID id, boolean hidden, String adminName) {
    requireItem(id);
    communityService.handleReport(CommunityTarget.POST, id, hidden ? ReportAction.HIDE : ReportAction.RESTORE, adminName);
  }

  /** 이미 끝났으면 기록도 남기지 않는다 */
  public void close(UUID id, String adminName) {
    gatherRepository.lock(id);
    AdminGatherItemResponse post = requireItem(id);
    if (post.item().finished()) {
      return;
    }
    gatherService.finish(post.item(), null, "세종캠퍼스에서 모집을 마쳤어요");
    adminActionRepository.insert(adminName, AdminActionType.GATHER_CLOSE, post.studentId(), post.item().title(), id);
  }

  private AdminGatherItemResponse requireItem(UUID id) {
    return adminGatherRepository.findItem(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
