package com.twinfang.sejongcampus.official.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.club.application.service.ClubImages;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Report;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.official.application.dto.request.AdminOfficialRequest;
import com.twinfang.sejongcampus.official.application.dto.response.AdminOfficialContentResponse;
import com.twinfang.sejongcampus.official.application.dto.response.AdminOfficialResponse;
import com.twinfang.sejongcampus.official.core.OfficialAccount;
import com.twinfang.sejongcampus.official.core.OfficialKind;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository.Operator;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialContentRepository;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialFollowRepository;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialReportRepository;
import java.time.Duration;
import java.util.Collection;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

/** 관리자가 단체를 만들고, 맡을 학생을 정하고, 멈추고, 지운다. 한 일은 모두 그 계정의 관리 기록에 남긴다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminOfficialService {

  /** 지운 계정의 글을 이만큼 보관한 뒤 완전히 지운다 */
  private static final Duration KEEP = Duration.ofDays(90);
  private static final int CLUB_INTRODUCTION_LIMIT = 60;

  private final OfficialAccountRepository accountRepository;
  private final OfficialFollowRepository followRepository;
  private final OfficialReportRepository reportRepository;
  private final OfficialContentRepository contentRepository;
  private final OfficialNotices notices;
  private final MemberRepository memberRepository;
  private final AdminActionRepository adminActionRepository;
  private final ClubImages clubImages;
  private final FileService fileService;

  /** 관리자가 만든 단체를 먼저, 그 안에서는 이름 순서로 준다 */
  @Transactional(readOnly = true)
  public List<AdminOfficialResponse> getAccounts() {
    return toResponses(accountRepository.findAll().stream()
        .sorted(Comparator.comparing((OfficialAccount it) -> it.kind() == OfficialKind.CLUB).thenComparing(OfficialAccount::name)).toList());
  }

  @Transactional(readOnly = true)
  public AdminOfficialResponse getAccount(UUID id) {
    return toResponses(List.of(find(id))).getFirst();
  }

  @Transactional(readOnly = true)
  public Page<AdminOfficialContentResponse> getContents(UUID id, FeedTarget target, int page, int size) {
    if (target == FeedTarget.STORY_ANSWER) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    Page<AdminOfficialContentResponse> found = contentRepository.find(id, target, PageRequest.of(page, size));
    if (target == FeedTarget.FEED_COMMENT) {
      return found;
    }
    List<UUID> ids = found.stream().map(AdminOfficialContentResponse::id).toList();
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(target == FeedTarget.STORY ? FilePurpose.STORY_IMAGE : FilePurpose.FEED_IMAGE, ids);
    Map<UUID, List<FileResponse>> kept = fileService.findKept(ids);
    return found.map(it -> it.withFiles((it.deletedAt() == null ? files : kept).getOrDefault(it.id(), List.of())));
  }

  @Transactional(readOnly = true)
  public List<AdminActionResponse> getActions(UUID id) {
    return adminActionRepository.findByTarget(id);
  }

  public UUID create(AdminOfficialRequest request, MultipartFile logo, String adminName) {
    if (request.kind() == OfficialKind.CLUB || request.leaderStudentId() == null) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    String name = request.name().strip();
    requireNewName(name, null);
    Member leader = findStudent(request.leaderStudentId());
    OfficialAccount account = find(accountRepository.create(request.kind(), name, request.introduction().strip()));
    if (logo != null) {
      fileService.saveByAdmin(FilePurpose.CLUB_LOGO, account.id(), logo);
    }
    record(adminName, AdminActionType.OFFICIAL_CREATE, "", account, "");
    makeLeader(account, leader, adminName);
    return account.id();
  }

  /** 동아리의 이름은 동아리에서 고친다 */
  public void update(UUID id, AdminOfficialRequest request, String adminName) {
    OfficialAccount account = find(id);
    String introduction = request.introduction().strip();
    if (account.kind() == OfficialKind.CLUB) {
      if (introduction.length() > CLUB_INTRODUCTION_LIMIT) {
        throw new CustomException(ErrorCode.INVALID_REQUEST, "동아리의 소개는 " + CLUB_INTRODUCTION_LIMIT + "자까지 쓸 수 있어요.");
      }
    } else {
      if (request.kind() == OfficialKind.CLUB) {
        throw new CustomException(ErrorCode.INVALID_REQUEST);
      }
      requireNewName(request.name().strip(), id);
      accountRepository.rename(id, request.kind(), request.name().strip());
    }
    accountRepository.introduce(account, introduction);
    record(adminName, AdminActionType.OFFICIAL_UPDATE, "", find(id), "이름과 소개");
  }

  public void changeLogo(UUID id, MultipartFile logo, String adminName) {
    OfficialAccount account = find(id);
    clubImages.delete(FilePurpose.CLUB_LOGO, id, false);
    fileService.saveByAdmin(FilePurpose.CLUB_LOGO, id, logo);
    record(adminName, AdminActionType.OFFICIAL_UPDATE, "", account, "로고");
  }

  public void changeLeader(UUID id, String studentId, String adminName) {
    makeLeader(lockGroup(id), findStudent(studentId), adminName);
  }

  public void addOperator(UUID id, String studentId, String adminName) {
    OfficialAccount account = lockGroup(id);
    Member member = findStudent(studentId);
    if (!accountRepository.addOperator(id, member.getId())) {
      throw new CustomException(ErrorCode.OFFICIAL_ALREADY_OPERATOR);
    }
    notices.notifyAdded(account, member.getId());
    record(adminName, AdminActionType.OFFICIAL_OPERATOR_ADD, member.getStudentId(), account, "");
  }

  public void removeOperator(UUID id, UUID memberId, String adminName) {
    OfficialAccount account = lockGroup(id);
    if (!accountRepository.removeOperator(id, memberId)) {
      throw notFound();
    }
    notices.notifyRemoved(account, memberId);
    record(adminName, AdminActionType.OFFICIAL_OPERATOR_REMOVE, memberRepository.findById(memberId).map(Member::getStudentId).orElse(""), account, "");
  }

  public void stop(UUID id, String reason, String adminName) {
    OfficialAccount account = find(id);
    accountRepository.stop(id, reason.strip());
    notices.notifyOperators(account, account.name() + " 계정이 멈췄어요", "까닭: " + reason.strip());
    record(adminName, AdminActionType.OFFICIAL_STOP, "", account, reason.strip());
  }

  public void resume(UUID id, String adminName) {
    OfficialAccount account = find(id);
    accountRepository.resume(id);
    notices.notifyOperators(account, account.name() + " 계정이 다시 열렸어요", "이제 단체 이름으로 올릴 수 있어요.");
    record(adminName, AdminActionType.OFFICIAL_RESUME, "", account, "");
  }

  /** 바로 숨기고 KEEP이 지나면 완전히 지운다 */
  public void delete(UUID id, String adminName) {
    OfficialAccount account = find(id);
    if (account.deletedAt() != null) {
      throw new CustomException(ErrorCode.OFFICIAL_CHANGED);
    }
    if (accountRepository.hasOngoingEvent(id)) {
      throw new CustomException(ErrorCode.OFFICIAL_EVENT_ONGOING);
    }
    accountRepository.delete(id);
    notices.notifyOperators(account, account.name() + " 계정을 더 쓸 수 없어요", "올린 글과 스토리, 학생 소식도 보이지 않아요. 궁금한 점은 문의해 주세요.");
    record(adminName, AdminActionType.OFFICIAL_DELETE, "", account, "");
  }

  public void restore(UUID id, String adminName) {
    OfficialAccount account = requireDeleted(id);
    accountRepository.restore(id);
    notices.notifyOperators(account, account.name() + " 계정이 돌아왔어요", "올린 글도 다시 볼 수 있어요.");
    record(adminName, AdminActionType.OFFICIAL_RESTORE, "", account, "");
  }

  /** 지운 계정을 기다리지 않고 완전히 지운다. 되돌릴 수 없다 */
  public void purge(UUID id, String reason, String adminName) {
    OfficialAccount account = requireDeleted(id);
    if (account.purgedAt() != null) {
      throw new CustomException(ErrorCode.OFFICIAL_CHANGED);
    }
    accountRepository.purge(id);
    record(adminName, AdminActionType.OFFICIAL_PURGE, "", account, reason.strip());
  }

  public void purgeExpired() {
    accountRepository.findExpired(KEEP).forEach(id -> purge(id, "지운 지 " + KEEP.toDays() + "일이 지났어요", "자동"));
  }

  public void handleReports(UUID id, String adminName) {
    OfficialAccount account = find(id);
    if (!reportRepository.handle(id, adminName)) {
      throw notFound();
    }
    record(adminName, AdminActionType.OFFICIAL_REPORT_HANDLE, "", account, "");
  }

  private void makeLeader(OfficialAccount account, Member member, String adminName) {
    accountRepository.addOperator(account.id(), member.getId());
    accountRepository.changeLeader(account.id(), member.getId());
    notices.notifyLeader(account, member.getId());
    record(adminName, AdminActionType.OFFICIAL_LEADER_CHANGE, member.getStudentId(), account, "");
  }

  private List<AdminOfficialResponse> toResponses(List<OfficialAccount> accounts) {
    Map<UUID, FileResponse> logos = clubImages.find(FilePurpose.CLUB_LOGO, accounts.stream().map(OfficialAccount::id).toList());
    Map<UUID, List<Operator>> operators = accountRepository.findOperators().stream().collect(Collectors.groupingBy(Operator::accountId));
    Map<UUID, Long> followers = followRepository.countAll();
    Map<UUID, Long> reports = reportRepository.countAll();
    // 신고 내용은 하나를 볼 때만 읽는다
    List<Report> opened = accounts.size() == 1 ? reportRepository.findOpen(accounts.getFirst().id()) : List.of();
    return accounts.stream().map(it -> new AdminOfficialResponse(it.id(), it.type(), it.kind(), it.name(), it.introduction(),
        logos.containsKey(it.id()) ? logos.get(it.id()).url() : null, it.stoppedAt(), it.stopReason(), it.deletedAt(),
        it.deletedAt() == null || it.purgedAt() != null ? null : it.deletedAt().plus(KEEP), it.purgedAt(),
        toOperators(operators.getOrDefault(it.id(), List.of())), followers.getOrDefault(it.id(), 0L), reports.getOrDefault(it.id(), 0L), opened)).toList();
  }

  private List<AdminOfficialResponse.Operator> toOperators(Collection<Operator> operators) {
    return operators.stream().map(it -> new AdminOfficialResponse.Operator(it.memberId(), it.studentId(), it.name(), it.role())).toList();
  }

  private OfficialAccount lockGroup(UUID id) {
    accountRepository.lock(id);
    OfficialAccount account = find(id);
    if (account.kind() == OfficialKind.CLUB) {
      throw new CustomException(ErrorCode.OFFICIAL_CLUB_ONLY);
    }
    return account;
  }

  private OfficialAccount requireDeleted(UUID id) {
    OfficialAccount account = find(id);
    if (account.deletedAt() == null) {
      throw new CustomException(ErrorCode.OFFICIAL_CHANGED);
    }
    return account;
  }

  // 동아리와 같은 이름도 막아서 다른 단체처럼 보이지 않게 한다
  private void requireNewName(String name, UUID id) {
    if (accountRepository.findAll().stream().anyMatch(it -> it.name().equals(name) && !it.id().equals(id))) {
      throw new CustomException(ErrorCode.ENTRY_GROUP_NAME_TAKEN);
    }
  }

  private Member findStudent(String studentId) {
    return memberRepository.findByStudentIdAndConsentedAtIsNotNull(studentId.strip())
        .orElseThrow(() -> new CustomException(ErrorCode.INVALID_REQUEST, "세종캠퍼스에 가입한 학번을 적어 주세요."));
  }

  private OfficialAccount find(UUID id) {
    return accountRepository.find(id).orElseThrow(this::notFound);
  }

  private void record(String adminName, AdminActionType type, String studentId, OfficialAccount account, String detail) {
    adminActionRepository.insert(adminName, type, studentId, detail.isEmpty() ? account.name() : account.name() + " · " + detail, account.id());
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
