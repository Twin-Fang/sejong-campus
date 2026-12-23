package com.twinfang.sejongcampus.notice.infrastructure.repository;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticeCategoryCountResponse;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import jakarta.persistence.EntityManager;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.CriteriaQuery;
import jakarta.persistence.criteria.Root;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Repository;

// JpaSpecificationExecutor는 묶어 세기를 지원하지 않아 같은 조건으로 직접 센다
@Repository
@RequiredArgsConstructor
public class NoticeCategoryCounter {

  private final EntityManager entityManager;

  public List<NoticeCategoryCountResponse> count(Specification<Notice> specification) {
    CriteriaBuilder builder = entityManager.getCriteriaBuilder();
    CriteriaQuery<NoticeCategoryCountResponse> query = builder.createQuery(NoticeCategoryCountResponse.class);
    Root<Notice> notice = query.from(Notice.class);
    query.select(builder.construct(NoticeCategoryCountResponse.class, notice.get("category"), builder.count(notice)))
        .where(specification.toPredicate(notice, query, builder))
        .groupBy(notice.get("category"));
    return entityManager.createQuery(query).getResultList();
  }
}
