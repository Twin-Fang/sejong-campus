package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.response.ClubEventResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubHomeResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubHomeResponse.Task;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPollResponse;
import com.twinfang.sejongcampus.club.application.service.ClubAccess.Viewer;
import com.twinfang.sejongcampus.club.core.ClubEventStatus;
import com.twinfang.sejongcampus.club.core.ClubTaskType;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubGuideRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubNoticeRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRosterRepository;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 공지, 행사, 투표와 내가 할 일을 한 번에 준다 */
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class ClubHomeService {

  private static final int NOTICES = 3;
  private static final int EVENTS_AND_POLLS = 10;

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubRosterRepository rosterRepository;
  private final ClubNoticeRepository noticeRepository;
  private final ClubGuideRepository guideRepository;
  private final ClubNoticeService noticeService;
  private final ClubEventService eventService;
  private final ClubPollService pollService;

  /** 내가 부원이거나 운영진인 모든 동아리. 한 학생이 속한 동아리는 몇 곳뿐이라 하나씩 모은다 */
  public List<ClubHomeResponse> getHomes(UUID memberId) {
    return clubMemberRepository.findClubIds(memberId).stream().map(clubId -> getHome(clubId, memberId)).toList();
  }

  public ClubHomeResponse getHome(UUID clubId, UUID memberId) {
    Viewer viewer = clubAccess.asMember(clubId, memberId);
    List<ClubEventResponse> events = eventService.getEvents(clubId, viewer, false, 0, EVENTS_AND_POLLS).getContent();
    List<ClubPollResponse> polls = pollService.getOpenPolls(clubId, viewer, EVENTS_AND_POLLS);
    return new ClubHomeResponse(clubId, clubMemberRepository.getClubName(clubId),
        clubMemberRepository.findGrade(clubId, memberId).orElse(null), clubMemberRepository.countPeople(clubId),
        noticeRepository.countUnread(clubId, memberId), findTasks(clubId, memberId, events, polls),
        noticeService.getNotices(clubId, viewer, 0, NOTICES).getContent(), events, polls);
  }

  private List<Task> findTasks(UUID clubId, UUID memberId, List<ClubEventResponse> events, List<ClubPollResponse> polls) {
    List<Task> tasks = new ArrayList<>();
    guideRepository.findUnread(clubId, memberId).forEach(guide -> tasks.add(new Task(ClubTaskType.GUIDE, guide.id(), guide.title())));
    // 고칠 점을 남긴 명부는 운영진이 처리할 차례다
    rosterRepository.find(clubId, memberId).filter(row -> row.confirmedAt() == null && row.correction() == null)
        .ifPresent(row -> tasks.add(new Task(ClubTaskType.ROSTER_CONFIRM, null, null)));
    events.stream().filter(event -> event.status() == ClubEventStatus.PENDING && !event.canceled())
        .forEach(event -> tasks.add(new Task(ClubTaskType.EVENT_INVITATION, event.id(), event.name())));
    events.stream().filter(event -> event.answerOpen() && event.myAttending() == null)
        .forEach(event -> tasks.add(new Task(ClubTaskType.EVENT_ANSWER, event.id(), event.name())));
    polls.stream().filter(poll -> poll.options().stream().noneMatch(ClubPollResponse.Option::mine))
        .forEach(poll -> tasks.add(new Task(ClubTaskType.POLL_ANSWER, poll.id(), poll.question())));
    return tasks;
  }
}
