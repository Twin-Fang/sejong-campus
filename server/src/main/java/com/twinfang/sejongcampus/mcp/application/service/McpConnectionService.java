package com.twinfang.sejongcampus.mcp.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.mcp.application.dto.response.AdminMcpConnectionResponse;
import com.twinfang.sejongcampus.mcp.application.dto.response.McpConnectionResponse;
import com.twinfang.sejongcampus.mcp.core.McpRedirect;
import com.twinfang.sejongcampus.mcp.infrastructure.repository.McpConnectionRepository;
import com.twinfang.sejongcampus.mcp.infrastructure.repository.McpConnectionRepository.McpConnection;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 연결을 끊으면 토큰이 함께 지워져 바로 쓸 수 없다 */
@Service
@RequiredArgsConstructor
@Transactional
public class McpConnectionService {

  private static final int MAX_ACTIONS = 20;

  private final McpConnectionRepository connectionRepository;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<McpConnectionResponse> getConnections(UUID memberId) {
    return connectionRepository.findByMember(memberId).stream().map(McpConnectionResponse::of).toList();
  }

  public void disconnect(UUID memberId, String id) {
    connectionRepository.delete(find(id, memberId).id());
  }

  @Transactional(readOnly = true)
  public List<AdminMcpConnectionResponse> search(String keyword) {
    return connectionRepository.search(keyword.strip()).stream().map(AdminMcpConnectionResponse::of).toList();
  }

  public void disconnectByAdmin(String id, String admin) {
    McpConnection connection = find(id, null);
    connectionRepository.delete(id);
    adminActionRepository.insert(admin, AdminActionType.MCP_DISCONNECT, connection.studentId(),
        connection.clientName() + " (" + McpRedirect.host(connection.redirectUri()) + ")");
  }

  @Transactional(readOnly = true)
  public List<AdminActionResponse> getActions() {
    return adminActionRepository.findRecent("MCP_", MAX_ACTIONS);
  }

  @Scheduled(initialDelayString = "PT4M", fixedDelayString = "PT10M")
  public void clean() {
    connectionRepository.deleteOld();
  }

  /** memberId가 null이면 관리자다. 남의 연결과 없는 연결을 구분해 알리지 않는다 */
  private McpConnection find(String id, UUID memberId) {
    return connectionRepository.find(id).filter(it -> memberId == null || memberId.equals(it.memberId()))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
