package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatShareResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ReportedMessageContextResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ReportedMessageContextResponse.Message;
import com.twinfang.sejongcampus.chat.application.dto.response.ReportedMessageResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatPublisher.ChatMessageChanged;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatReportRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatReportRepository.Nearby;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatReportRepository.Reported;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Report;
import com.twinfang.sejongcampus.community.core.ReportAction;
import com.twinfang.sejongcampus.emoticon.application.dto.response.SentEmoticonResponse;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 채팅 신고. 신고된 메시지와 앞뒤만 다루고, 앞뒤 대화를 본 것도 관리 기록에 남긴다. 전체 대화는 AdminChatService가 준다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminChatReportService {

  private static final int NEARBY_LIMIT = 5;

  private final ChatReportRepository reportRepository;
  private final AdminActionRepository adminActionRepository;
  private final ChatFiles chatFiles;
  private final ChatReferences chatReferences;
  private final ChatPinService pinService;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public Page<ReportedMessageResponse> getReports(boolean open, int page, int size) {
    Page<ReportedMessageResponse> messages = reportRepository.find(open, PageRequest.of(page, size));
    List<UUID> ids = messages.map(ReportedMessageResponse::id).toList();
    Map<UUID, List<Report>> reports = reportRepository.findReports(ids);
    Map<UUID, List<FileResponse>> files = chatFiles.find(ids);
    Map<UUID, SentEmoticonResponse> emoticons = chatFiles.findEmoticons(messages.map(ReportedMessageResponse::emoticon).stream(), true);
    Map<UUID, AdminChatShareResponse> shares = chatReferences.findSharesForAdmin(messages.map(ReportedMessageResponse::shared).stream());
    return messages.map(message -> message.with(reports.get(message.id()), files.getOrDefault(message.id(), List.of()),
        message.emoticon() == null ? null : emoticons.get(message.emoticon().id()),
        message.shared() == null ? null : shares.getOrDefault(message.shared().id(), message.shared())));
  }

  public ReportedMessageContextResponse getContext(UUID messageId, String adminName) {
    record(requireReported(messageId), AdminActionType.CHAT_VIEW, adminName);
    return new ReportedMessageContextResponse(findNearby(messageId, true).reversed(), findNearby(messageId, false));
  }

  public void handle(UUID messageId, ReportAction action, String adminName) {
    Reported reported = requireReported(messageId);
    record(reported, switch (action) {
      case HIDE -> AdminActionType.CHAT_HIDE;
      case RESTORE -> AdminActionType.CHAT_RESTORE;
      case DISMISS -> AdminActionType.CHAT_DISMISS;
    }, adminName);
    if (action != ReportAction.DISMISS) {
      reportRepository.setHidden(messageId, action == ReportAction.HIDE);
      eventPublisher.publishEvent(new ChatMessageChanged(messageId));
      if (action == ReportAction.HIDE) {
        pinService.unpinHidden(messageId);
      }
    }
    reportRepository.handle(messageId, adminName);
  }

  @Transactional(readOnly = true)
  public StoredFile getFile(UUID messageId, UUID fileId) {
    return chatFiles.get(requireReported(messageId).id(), fileId);
  }

  private List<Message> findNearby(UUID messageId, boolean before) {
    List<Nearby> nearby = reportRepository.findNearby(messageId, before, NEARBY_LIMIT);
    Map<UUID, List<FileResponse>> files = chatFiles.find(nearby.stream().map(Nearby::id).toList());
    return nearby.stream()
        .map(it -> toMessage(it, files.getOrDefault(it.id(), List.of())))
        .toList();
  }

  private Message toMessage(Nearby nearby, List<FileResponse> files) {
    int photoCount = (int) files.stream().filter(file -> file.fileType().isImage()).count();
    return new Message(nearby.sender(), nearby.content(), photoCount, files.size() - photoCount, nearby.createdAt());
  }

  // 메시지 내용은 기한 없이 남는 관리 기록에 옮기지 않는다
  private void record(Reported reported, AdminActionType type, String adminName) {
    adminActionRepository.insert(adminName, type, reported.studentId() == null ? "" : reported.studentId(), reported.title());
  }

  private Reported requireReported(UUID messageId) {
    return reportRepository.findReported(messageId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
