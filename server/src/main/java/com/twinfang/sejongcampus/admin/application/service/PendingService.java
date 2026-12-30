package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.PendingResponse;
import com.twinfang.sejongcampus.campus.application.service.CampusService;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatReportRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRoomRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityReportRepository;
import com.twinfang.sejongcampus.coursereview.infrastructure.repository.CourseReviewRepository;
import com.twinfang.sejongcampus.emoticon.core.EmoticonPackStatus;
import com.twinfang.sejongcampus.emoticon.infrastructure.repository.EmoticonPackRepository;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRefundRepository;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRepository;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamReuploadRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedReportRepository;
import com.twinfang.sejongcampus.game.infrastructure.repository.AdminGameRepository;
import com.twinfang.sejongcampus.gather.infrastructure.repository.AdminGatherRepository;
import com.twinfang.sejongcampus.inquiry.core.InquiryStatus;
import com.twinfang.sejongcampus.inquiry.infrastructure.repository.InquiryRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.ProfileReportRepository;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialReportRepository;
import com.twinfang.sejongcampus.review.application.service.NoticeReviewService;
import com.twinfang.sejongcampus.review.core.ReviewStatus;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerReportRepository;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.AdminQuizRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.AdminShopRepository;
import com.twinfang.sejongcampus.showcase.core.ShowcaseStatus;
import com.twinfang.sejongcampus.showcase.infrastructure.repository.ShowcaseRepository;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsTab;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsReportRepository;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsRepository;
import com.twinfang.sejongcampus.support.infrastructure.repository.SupportRoomRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 처리할 일의 건수. 화면의 목록과 어긋나지 않게 목록을 주는 조회를 그대로 불러 전체 수만 쓴다 */
@Service
@RequiredArgsConstructor
public class PendingService {

  private static final Pageable COUNT_ONLY = PageRequest.of(0, 1);

  private final InquiryRepository inquiryRepository;
  private final CommunityReportRepository communityReportRepository;
  private final ChatReportRepository chatReportRepository;
  private final FeedReportRepository feedReportRepository;
  private final AnswerReportRepository answerReportRepository;
  private final CourseReviewRepository courseReviewRepository;
  private final ExamRepository examRepository;
  private final ExamReuploadRepository examReuploadRepository;
  private final ExamRefundRepository examRefundRepository;
  private final ProfileReportRepository profileReportRepository;
  private final NoticeReviewService noticeReviewService;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubLeaderRoomRepository clubLeaderRoomRepository;
  private final ShowcaseRepository showcaseRepository;
  private final EmoticonPackRepository emoticonPackRepository;
  private final CampusService campusService;
  private final AdminGatherRepository adminGatherRepository;
  private final OfficialReportRepository officialReportRepository;
  private final StudentNewsRepository studentNewsRepository;
  private final StudentNewsReportRepository studentNewsReportRepository;
  private final AdminGameRepository adminGameRepository;
  private final AdminShopRepository adminShopRepository;
  private final SupportRoomRepository supportRoomRepository;
  private final AdminQuizRepository adminQuizRepository;

  @Transactional(readOnly = true)
  public PendingResponse getPending() {
    return new PendingResponse(
        inquiryRepository.countByStatusNot(InquiryStatus.DONE),
        communityReportRepository.find(true, COUNT_ONLY).getTotalElements(),
        chatReportRepository.find(true, COUNT_ONLY).getTotalElements(),
        feedReportRepository.find(true, COUNT_ONLY).getTotalElements(),
        answerReportRepository.find(true, COUNT_ONLY).getTotalElements(),
        courseReviewRepository.findReported(false, COUNT_ONLY).getTotalElements(),
        examRepository.findForAdmin(false, COUNT_ONLY).getTotalElements() + examReuploadRepository.findBlocks(false, COUNT_ONLY).getTotalElements()
            + examReuploadRepository.findSimilarities(COUNT_ONLY).getTotalElements(),
        profileReportRepository.find(true, COUNT_ONLY).getTotalElements(),
        noticeReviewService.getReviews(ReviewStatus.OPEN, 0, 1).getTotalElements(),
        clubMemberRepository.findPending().size(),
        clubLeaderRoomRepository.countUnread(),
        showcaseRepository.findByStatusOrderByCreatedAtDescId(ShowcaseStatus.PENDING, COUNT_ONLY).getTotalElements(),
        emoticonPackRepository.countByStatus(EmoticonPackStatus.PENDING),
        campusService.getAdminEvents().stream().filter(event -> !event.hidden() && event.buildings().isEmpty()).count(),
        adminGatherRepository.countReported(),
        officialReportRepository.countOpen(),
        studentNewsRepository.count(StudentNewsTab.PENDING),
        studentNewsReportRepository.countReported(true),
        adminGameRepository.countReported(),
        adminShopRepository.findReports(null, true, COUNT_ONLY).getTotalElements(),
        supportRoomRepository.countUnread(),
        adminQuizRepository.countReported(),
        examRefundRepository.find(false, COUNT_ONLY).getTotalElements());
  }
}
