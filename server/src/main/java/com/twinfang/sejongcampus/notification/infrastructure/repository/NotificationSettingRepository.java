package com.twinfang.sejongcampus.notification.infrastructure.repository;

import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface NotificationSettingRepository extends JpaRepository<NotificationSetting, UUID> {

  // 가입했고 이용이 정지되지 않았으며 전체 알림을 끄지 않은 학생
  @Query(value = """
      select m.id from member m left join notification_setting s on s.member_id = m.id
      where m.consented_at is not null and coalesce(s.enabled, true)
        and not exists (select 1 from suspension x where x.student_id = m.student_id and x.scope = 'SERVICE'
          and x.lifted_at is null and (x.ends_at is null or x.ends_at > now()))""", nativeQuery = true)
  List<UUID> findReceivers();

  @Modifying
  @Query(value = "insert into notification_setting (member_id) values (:memberId) on conflict do nothing", nativeQuery = true)
  void createIfAbsent(UUID memberId);

  // 스위치를 빠르게 여러 개 눌러도 앞의 변경을 덮어쓰지 않게 잠근다
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("select s from NotificationSetting s where s.memberId = :memberId")
  NotificationSetting findForUpdate(UUID memberId);

  // 관심 분야를 그대로 따르는 학생(null)은 바꿀 것이 없다
  @Modifying
  @Query(value = """
      update notification_setting set interests = array_append(interests, cast(:interest as varchar))
      where member_id = :memberId and interests is not null and not (:interest = any (interests))""", nativeQuery = true)
  void addInterest(UUID memberId, String interest);

  @Modifying
  @Query(value = """
      update notification_setting set interests = array_remove(interests, cast(:interest as varchar))
      where member_id = :memberId and interests is not null""", nativeQuery = true)
  void removeInterest(UUID memberId, String interest);
}
