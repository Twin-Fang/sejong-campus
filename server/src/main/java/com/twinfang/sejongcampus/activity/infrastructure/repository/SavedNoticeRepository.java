package com.twinfang.sejongcampus.activity.infrastructure.repository;

import com.twinfang.sejongcampus.activity.infrastructure.entity.SavedNotice;
import com.twinfang.sejongcampus.activity.infrastructure.entity.SavedNoticeId;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

// 열람 기록(notice_view)은 엔티티 없이 여기서 읽고 쓴다
public interface SavedNoticeRepository extends JpaRepository<SavedNotice, SavedNoticeId> {

  @Query("select s from SavedNotice s join fetch s.notice where s.memberId = :memberId order by s.savedAt desc")
  List<SavedNotice> findAllWithNotice(UUID memberId);

  interface NoticeView {
    UUID getNoticeId();

    Instant getViewedAt();
  }

  @Query(value = "select notice_id as noticeId, viewed_at as viewedAt from notice_view where member_id = :memberId", nativeQuery = true)
  List<NoticeView> findViews(UUID memberId);

  // 다시 저장해도 처음 저장한 시각을 유지한다
  @Modifying
  @Query(value = """
      insert into saved_notice (member_id, notice_id, saved_at, known_apply_end)
      select :memberId, n.id, now(), n.apply_end from notice n where n.id = :noticeId
      on conflict (member_id, notice_id) do nothing""", nativeQuery = true)
  void save(UUID memberId, UUID noticeId);

  @Modifying
  @Query("delete from SavedNotice s where s.memberId = :memberId and s.noticeId = :noticeId")
  void delete(UUID memberId, UUID noticeId);

  @Modifying
  @Query(value = """
      insert into notice_view (member_id, notice_id, viewed_at) values (:memberId, :noticeId, now())
      on conflict (member_id, notice_id) do update set viewed_at = excluded.viewed_at""", nativeQuery = true)
  void recordView(UUID memberId, UUID noticeId);
}
