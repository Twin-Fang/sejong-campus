package com.twinfang.sejongcampus.notice.application.service;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticePost;
import com.twinfang.sejongcampus.notice.core.ExternalSources;
import com.twinfang.sejongcampus.notice.core.RecurringTitle;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

// 같은 공지가 지난번에 언제 올라왔는지 찾는다. 앞날은 예측하지 않고 지난 사실만 준다
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class PastNoticeService {

  private static final int LIMIT = 3;
  // 이 안에 다시 올라온 글은 기간 연장이나 재공고로 보고 처음 글만 남긴다
  private static final int SAME_ROUND_DAYS = 90;
  // 가장 최근 글이 이보다 오래됐으면 그사이 제목이 바뀌어 놓친 것일 수 있어 지난번이라고 말하지 않는다
  private static final int RECENT_YEARS = 2;

  private final NoticeRepository noticeRepository;

  public List<NoticePost> getPastPosts(Notice notice) {
    if (ExternalSources.NAMES.contains(notice.getSource())) {
      return List.of();
    }
    LocalDate before = notice.getPublishedAt().minusDays(SAME_ROUND_DAYS);
    List<NoticePost> rounds = new ArrayList<>();
    // 오래된 글부터 온다
    noticeRepository.findPostsBySource(notice.getSource()).stream()
        .filter(post -> post.publishedAt().isBefore(before) && RecurringTitle.isSameNotice(notice.getTitle(), post.title()))
        .filter(post -> rounds.isEmpty() || post.publishedAt().isAfter(rounds.getLast().publishedAt().plusDays(SAME_ROUND_DAYS)))
        .forEach(rounds::add);
    if (rounds.isEmpty() || rounds.getLast().publishedAt().isBefore(before.minusYears(RECENT_YEARS))) {
      return List.of();
    }
    return rounds.reversed().stream().limit(LIMIT).toList();
  }
}
