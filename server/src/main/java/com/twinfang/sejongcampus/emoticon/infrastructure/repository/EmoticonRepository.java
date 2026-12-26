package com.twinfang.sejongcampus.emoticon.infrastructure.repository;

import com.twinfang.sejongcampus.emoticon.infrastructure.entity.Emoticon;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface EmoticonRepository extends JpaRepository<Emoticon, UUID> {

  List<Emoticon> findByPackIdInAndRemovedAtIsNullOrderBySortOrder(Collection<UUID> packIds);

  /** sortOrder가 0이면 대표 그림이다 */
  List<Emoticon> findByPackIdInAndRemovedAtIsNullAndSortOrder(Collection<UUID> packIds, int sortOrder);
}
