package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.application.dto.response.EntryGroupResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EntryGroupResponse.Manager;
import com.twinfang.sejongcampus.event.application.dto.response.EventStatusResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventSummaryResponse;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryEventRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryGroupRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryGroupRepository.GroupManagerRow;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Supplier;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

/** 관리자가 행사를 올릴 단체와 맡을 사람을 정하고, 모든 행사를 보고 취소한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminEventService {

  private final EntryGroupRepository groupRepository;
  private final EntryEventRepository eventRepository;
  private final EntryMethods entryMethods;
  private final EventHostService eventHostService;
  private final MemberRepository memberRepository;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<EntryGroupResponse> getGroups() {
    Map<UUID, List<Manager>> managers = groupRepository.findManagers().stream().collect(Collectors.groupingBy(GroupManagerRow::groupId,
        Collectors.mapping(it -> new Manager(it.memberId(), it.studentId(), it.name(), it.major()), Collectors.toList())));
    return groupRepository.findAll().stream()
        .map(it -> new EntryGroupResponse(it.id(), it.name(), managers.getOrDefault(it.id(), List.of()))).toList();
  }

  public UUID createGroup(String name, String adminName) {
    UUID id = withUniqueName(() -> groupRepository.create(name.strip()));
    adminActionRepository.insert(adminName, AdminActionType.ENTRY_GROUP_CREATE, name.strip());
    return id;
  }

  public void renameGroup(UUID id, String name, String adminName) {
    if (!withUniqueName(() -> groupRepository.rename(id, name.strip()))) {
      throw notFound();
    }
    adminActionRepository.insert(adminName, AdminActionType.ENTRY_GROUP_UPDATE, name.strip());
  }

  public void addManager(UUID groupId, String studentId, String adminName) {
    String groupName = groupName(groupId);
    Member member = memberRepository.findByStudentIdAndConsentedAtIsNotNull(studentId.strip())
        .orElseThrow(() -> new CustomException(ErrorCode.INVALID_REQUEST, "세종캠퍼스에 가입한 학번을 적어 주세요."));
    groupRepository.addManager(groupId, member.getId());
    adminActionRepository.insert(adminName, AdminActionType.ENTRY_GROUP_MANAGER_ADD, member.getStudentId(), groupName);
  }

  public void removeManager(UUID groupId, UUID memberId, String adminName) {
    String groupName = groupName(groupId);
    if (!groupRepository.removeManager(groupId, memberId)) {
      throw notFound();
    }
    String studentId = memberRepository.findById(memberId).map(Member::getStudentId).orElse("");
    adminActionRepository.insert(adminName, AdminActionType.ENTRY_GROUP_MANAGER_REMOVE, studentId, groupName);
  }

  @Transactional(readOnly = true)
  public Page<EventSummaryResponse> getEvents(int page, int size) {
    return eventRepository.findAll(PageRequest.of(page, size))
        .map(event -> EventSummaryResponse.of(event, entryMethods.get(event.method()), null));
  }

  @Transactional(readOnly = true)
  public EventStatusResponse getStatus(UUID eventId) {
    return eventHostService.getStatus(eventRepository.find(eventId).orElseThrow(this::notFound));
  }

  // 취소한 뒤 접수가 새로 읽어야 해서 취소가 먼저 저장되게 한다
  @Transactional(propagation = Propagation.NOT_SUPPORTED)
  public void cancelEvent(UUID eventId, String adminName) {
    adminActionRepository.insert(adminName, AdminActionType.ENTRY_EVENT_CANCEL, eventHostService.cancel(eventId));
  }

  private <T> T withUniqueName(Supplier<T> work) {
    try {
      return work.get();
    } catch (DuplicateKeyException e) {
      throw new CustomException(ErrorCode.ENTRY_GROUP_NAME_TAKEN);
    }
  }

  private String groupName(UUID id) {
    String name = groupRepository.getName(id);
    if (name == null) {
      throw notFound();
    }
    return name;
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
