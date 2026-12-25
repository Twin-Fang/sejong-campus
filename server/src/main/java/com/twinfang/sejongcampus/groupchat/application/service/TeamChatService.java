package com.twinfang.sejongcampus.groupchat.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatPushNotifier;
import com.twinfang.sejongcampus.chat.application.service.ChatRoomService;
import com.twinfang.sejongcampus.chat.core.ChatEntrant;
import com.twinfang.sejongcampus.chat.core.ChatGroup;
import com.twinfang.sejongcampus.chat.core.ChatMember;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository.Participant;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.friend.application.dto.response.FriendResponse;
import com.twinfang.sejongcampus.friend.application.service.FriendService;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamCandidatesResponse.Candidate;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamCandidatesResponse.CandidateState;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamCandidatesResponse.CourseCandidates;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamCandidatesResponse;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamInvitationResponse;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamInviteLinkResponse;
import com.twinfang.sejongcampus.groupchat.infrastructure.repository.CourseChatRoomRepository.Classmate;
import com.twinfang.sejongcampus.groupchat.infrastructure.repository.CourseChatRoomRepository;
import com.twinfang.sejongcampus.groupchat.infrastructure.repository.TeamChatRoomRepository.TeamChatRoom;
import com.twinfang.sejongcampus.groupchat.infrastructure.repository.TeamChatRoomRepository;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.Base64;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.security.crypto.keygen.Base64StringKeyGenerator;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 학생이 이름을 정해 만드는 채팅방. 친구나 과목 채팅방에 함께 있는 학생을 부르거나, 초대 링크로 들어온다 */
@Service
@RequiredArgsConstructor
@Transactional
public class TeamChatService {

  private static final ChatRoomKind KIND = ChatRoomKind.TEAM_GROUP;
  private static final Base64StringKeyGenerator CODES = new Base64StringKeyGenerator(Base64.getUrlEncoder().withoutPadding(), 32);

  private final TeamChatRoomRepository teamChatRoomRepository;
  private final CourseChatRoomRepository courseChatRoomRepository;
  private final ChatRoomService chatRoomService;
  private final FriendService friendService;
  private final MemberService memberService;
  private final CommunityRestrictionService restrictionService;
  private final ApplicationEventPublisher eventPublisher;

  /** 만들고 들어간다. 돌려주는 id는 대화할 채팅방이다 */
  public UUID create(UUID memberId, String name, List<UUID> invitedIds) {
    restrictionService.requireWritable(memberId);
    UUID id = teamChatRoomRepository.create(name, memberId, CODES.generateKey());
    UUID roomId = chatRoomService.openGroup(KIND, id, name, entrant(memberId));
    invite(memberId, roomId, name, invitedIds);
    return roomId;
  }

  /** roomId가 있으면 그 방에 이미 있거나 나갔던 학생인지도 준다 */
  @Transactional(readOnly = true)
  public TeamCandidatesResponse getCandidates(UUID memberId, UUID roomId) {
    Map<UUID, CandidateState> states = roomId == null ? Map.of() : findStates(memberId, roomId);
    List<UUID> friendIds = friendService.findFriendIds(memberId);
    List<Classmate> classmates = courseChatRoomRepository.findClassmates(memberId);
    Map<UUID, Candidate> candidates = friendService.findReachable(memberId, union(friendIds, classmates)).stream()
        .map(member -> toCandidate(member, states.getOrDefault(member.memberId(), CandidateState.INVITABLE)))
        .collect(Collectors.toMap(Candidate::memberId, Function.identity(), (first, same) -> first, LinkedHashMap::new));
    Map<UUID, List<Classmate>> courses = classmates.stream()
        .collect(Collectors.groupingBy(Classmate::courseId, LinkedHashMap::new, Collectors.toList()));
    return new TeamCandidatesResponse(pick(candidates, friendIds), courses.values().stream()
        .map(members -> new CourseCandidates(members.getFirst().courseName(), members.getFirst().section(),
            pick(candidates, members.stream().map(Classmate::memberId).toList())))
        .toList());
  }

  /** 방에 있는 누구나 부른다. 한 명이라도 부를 수 없으면 아무도 부르지 않는다 */
  public void invite(UUID memberId, UUID roomId, List<UUID> invitedIds) {
    restrictionService.requireWritable(memberId);
    invite(memberId, roomId, requireTeam(memberId, roomId).name(), invitedIds);
  }

  @Transactional(readOnly = true)
  public TeamInviteLinkResponse getInviteLink(UUID memberId, UUID roomId) {
    TeamChatRoom team = requireTeam(memberId, roomId);
    return toLink(team.inviteCode(), isLeader(team, memberId));
  }

  /** 전에 보낸 링크로는 들어올 수 없게 된다 */
  public TeamInviteLinkResponse renewInviteLink(UUID memberId, UUID roomId) {
    TeamChatRoom team = requireTeam(memberId, roomId);
    if (!isLeader(team, memberId)) {
      throw new CustomException(ErrorCode.TEAM_OWNER_ONLY);
    }
    String code = CODES.generateKey();
    teamChatRoomRepository.changeCode(team.id(), code);
    return toLink(code, true);
  }

  @Transactional(readOnly = true)
  public TeamInvitationResponse getInvitation(UUID memberId, String code) {
    TeamChatRoom team = teamChatRoomRepository.findByCode(code).orElseThrow(this::expired);
    ChatGroup group = requireGroup(team, memberId);
    return new TeamInvitationResponse(team.name(), group.memberCount(), group.joined() ? group.roomId() : null);
  }

  /** 나갔던 사람도 링크로는 다시 들어온다 */
  public UUID join(UUID memberId, String code) {
    TeamChatRoom team = teamChatRoomRepository.lockByCode(code).orElseThrow(this::expired);
    requireGroup(team, memberId);
    return chatRoomService.openGroup(KIND, team.id(), team.name(), entrant(memberId));
  }

  private void invite(UUID memberId, UUID roomId, String name, List<UUID> invitedIds) {
    Set<UUID> requested = new HashSet<>(invitedIds);
    Set<UUID> allowed = union(friendService.findFriendIds(memberId), courseChatRoomRepository.findClassmates(memberId));
    allowed.retainAll(requested);
    List<FriendResponse> invited = friendService.findReachable(memberId, allowed);
    if (invited.size() != requested.size()) {
      throw new CustomException(ErrorCode.TEAM_INVITE_UNAVAILABLE);
    }
    String inviter = memberService.getMember(memberId).getName();
    for (FriendResponse member : invited) {
      if (chatRoomService.invite(KIND, roomId, entrant(member.memberId()))) {
        eventPublisher.publishEvent(new NotificationRequested(member.memberId(), NotificationKind.TEAM_INVITED,
            NotificationKind.TEAM_INVITED + ":" + roomId, inviter + " 님이 팀 채팅방에 불렀어요", name, ChatPushNotifier.path(roomId)));
      }
    }
  }

  private Set<UUID> union(List<UUID> friendIds, List<Classmate> classmates) {
    Set<UUID> ids = new HashSet<>(friendIds);
    classmates.forEach(classmate -> ids.add(classmate.memberId()));
    return ids;
  }

  private Map<UUID, CandidateState> findStates(UUID memberId, UUID roomId) {
    requireTeam(memberId, roomId);
    return chatRoomService.findMembers(roomId).stream()
        .collect(Collectors.toMap(ChatMember::memberId, member -> member.left() ? CandidateState.LEFT : CandidateState.JOINED));
  }

  private List<Candidate> pick(Map<UUID, Candidate> candidates, List<UUID> memberIds) {
    return candidates.values().stream().filter(candidate -> memberIds.contains(candidate.memberId())).toList();
  }

  private TeamChatRoom requireTeam(UUID memberId, UUID roomId) {
    Participant participant = chatRoomService.requireParticipant(roomId, memberId);
    if (participant.kind() != KIND) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    return teamChatRoomRepository.find(participant.targetId());
  }

  private boolean isLeader(TeamChatRoom team, UUID memberId) {
    return teamChatRoomRepository.findLeaderId(team.id()).filter(memberId::equals).isPresent();
  }

  // 모두 나간 방의 링크는 쓸 수 없다
  private ChatGroup requireGroup(TeamChatRoom team, UUID memberId) {
    return Optional.ofNullable(chatRoomService.findGroups(KIND, List.of(team.id()), memberId).get(team.id()))
        .filter(group -> group.memberCount() > 0).orElseThrow(this::expired);
  }

  private TeamInviteLinkResponse toLink(String code, boolean renewable) {
    return new TeamInviteLinkResponse(code, "/chat/join?code=" + code, renewable);
  }

  private Candidate toCandidate(FriendResponse member, CandidateState state) {
    return new Candidate(member.memberId(), member.name(), member.admissionYear(), member.major(), member.avatar(), state);
  }

  private ChatEntrant entrant(UUID memberId) {
    return new ChatEntrant(memberId, AuthorDisplay.FULL);
  }

  private CustomException expired() {
    return new CustomException(ErrorCode.TEAM_INVITE_EXPIRED);
  }
}
