package com.twinfang.sejongcampus.notice.application.service;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticePost;
import com.twinfang.sejongcampus.notice.core.RecurringTitle;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

// 같은 장학이 지난번에 언제 올라왔는지 찾는다. 장학은 시기 예측이 기준(80%)에 못 미쳐 지난 사실만 보여 준다(#345)
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class PastNoticeService {

  private static final String SOURCE = "장학";
  private static final int LIMIT = 3;
  // 이 안에 다시 올라온 글은 기간 연장이나 재공고로 보고 처음 글만 남긴다
  private static final int SAME_ROUND_DAYS = 90;

  private final NoticeRepository noticeRepository;

  public List<NoticePost> getPastPosts(Notice notice) {
    if (!SOURCE.equals(notice.getSource())) {
      return List.of();
    }
    LocalDate before = notice.getPublishedAt().minusDays(SAME_ROUND_DAYS);
    List<NoticePost> rounds = new ArrayList<>();
    // 오래된 글부터 온다
    noticeRepository.findPostsBySource(SOURCE).stream()
        .filter(post -> post.publishedAt().isBefore(before) && RecurringTitle.isSameNotice(notice.getTitle(), post.title()))
        .filter(post -> rounds.isEmpty() || post.publishedAt().isAfter(rounds.getLast().publishedAt().plusDays(SAME_ROUND_DAYS)))
        .forEach(rounds::add);
    return rounds.reversed().stream().limit(LIMIT).toList();
  }
}
