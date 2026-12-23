package com.twinfang.sejongcampus.showcase.infrastructure.repository;

import com.twinfang.sejongcampus.showcase.infrastructure.entity.ShowcaseAd;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface ShowcaseAdRepository extends JpaRepository<ShowcaseAd, UUID> {

  String RUNNING = """
       ad.startsOn <= :today AND ad.endsOn >= :today
       AND EXISTS (SELECT 1 FROM Showcase showcase WHERE showcase.id = ad.showcaseId
         AND showcase.status = com.twinfang.sejongcampus.showcase.core.ShowcaseStatus.APPROVED)
      """;

  @Query("SELECT ad FROM ShowcaseAd ad WHERE " + RUNNING)
  List<ShowcaseAd> findRunning(LocalDate today);

  List<ShowcaseAd> findByShowcaseIdInOrderByStartsOnDesc(Collection<UUID> showcaseIds);

  @Modifying
  @Query("UPDATE ShowcaseAd ad SET ad.impressionCount = ad.impressionCount + 1 WHERE ad.id = :id AND " + RUNNING)
  void addImpression(UUID id, LocalDate today);

  @Modifying
  @Query("UPDATE ShowcaseAd ad SET ad.clickCount = ad.clickCount + 1 WHERE ad.id = :id AND " + RUNNING)
  void addClick(UUID id, LocalDate today);
}
