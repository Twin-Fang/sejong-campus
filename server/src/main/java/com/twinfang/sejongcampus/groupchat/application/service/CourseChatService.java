package com.twinfang.sejongcampus.groupchat.application.service;

import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse;
import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.academic.core.AcademicData.CurrentCourse;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.chat.application.service.ChatRoomService;
import com.twinfang.sejongcampus.chat.core.ChatEntrant;
import com.twinfang.sejongcampus.chat.core.ChatGroup;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.groupchat.application.dto.response.CourseChatResponse;
import com.twinfang.sejongcampus.groupchat.infrastructure.repository.CourseChatRoomRepository.CourseChatRoom;
import com.twinfang.sejongcampus.groupchat.infrastructure.repository.CourseChatRoomRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 이번 학기에 듣는 과목과 분반마다 하나인 채팅방. 학교에서 받은 수강 내역에 있는 학생만 들어간다. 학기가 바뀌면 새로 들어갈 수 없다 */
@Service
@RequiredArgsConstructor
@Transactional
public class CourseChatService {

  private static final ChatRoomKind KIND = ChatRoomKind.COURSE_GROUP;
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final AcademicService academicService;
  private final CourseChatRoomRepository courseChatRoomRepository;
  private final ChatRoomService chatRoomService;

  /** 들어가지 않은 과목도 준다 */
  @Transactional(readOnly = true)
  public List<CourseChatResponse> getRooms(UUID memberId) {
    List<CurrentCourse> courses = findCourses(memberId);
    if (courses.isEmpty()) {
      return List.of();
    }
    List<CourseChatRoom> rooms = courseChatRoomRepository.findAll(currentTerm(), courses.stream().map(CurrentCourse::courseNumber).toList());
    Map<UUID, ChatGroup> groups = chatRoomService.findGroups(KIND, rooms.stream().map(CourseChatRoom::id).toList(), memberId);
    return courses.stream().map(course -> toResponse(course, rooms.stream()
        .filter(room -> room.courseNumber().equals(course.courseNumber()) && room.section().equals(course.section()))
        .findFirst().map(room -> groups.get(room.id())).orElse(null))).toList();
  }

  /** 처음 들어가는 사람이 방을 만든다. 이미 들어와 있으면 그대로 두고 대화할 채팅방의 id를 준다 */
  public UUID enter(UUID memberId, String courseNumber, String section) {
    CurrentCourse course = findCourses(memberId).stream()
        .filter(it -> it.courseNumber().equals(courseNumber) && it.section().equals(section)).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.COURSE_CHAT_ONLY));
    UUID id = courseChatRoomRepository.findOrCreate(currentTerm(), courseNumber, section, course.name());
    return chatRoomService.openGroup(KIND, id, course.name(), new ChatEntrant(memberId, AuthorDisplay.FULL));
  }

  /** 이번 학기에 듣는 과목. 지난 학기에 받고 아직 새로 받지 않은 수강 내역은 쓰지 않는다 */
  @Transactional(readOnly = true)
  public List<CurrentCourse> findCourses(UUID memberId) {
    AcademicResponse.Result result = academicService.getAcademic(memberId).result();
    return result == null || result.currentTerm().compareTo(currentTerm()) != 0 ? List.of() : result.currentCourses();
  }

  private Term currentTerm() {
    return Term.at(LocalDate.now(SEOUL));
  }

  private CourseChatResponse toResponse(CurrentCourse course, ChatGroup group) {
    return new CourseChatResponse(course.courseNumber(), course.section(), course.name(), group == null ? 0 : group.memberCount(),
        group == null || !group.joined() ? null : group.roomId());
  }
}
