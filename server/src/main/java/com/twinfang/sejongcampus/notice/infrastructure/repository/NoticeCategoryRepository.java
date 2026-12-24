package com.twinfang.sejongcampus.notice.infrastructure.repository;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeCategoryCountResponse;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import jakarta.persistence.EntityManager;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.CriteriaQuery;
import jakarta.persistence.criteria.Path;
import jakarta.persistence.criteria.Root;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Repository;

// JpaSpecificationExecutor는 묶어서 세지 못해 직접 조회한다
@Repository
@RequiredArgsConstructor
public class NoticeCategoryRepository {

  private final EntityManager entityManager;

  public List<NoticeCategoryCountResponse> count(Specification<Notice> specification) {
    CriteriaBuilder builder = entityManager.getCriteriaBuilder();
    CriteriaQuery<NoticeCategoryCountResponse> query = builder.createQuery(NoticeCategoryCountResponse.class);
    Root<Notice> notice = query.from(Notice.class);
    Path<Interest> category = notice.get("category");
    query.select(builder.construct(NoticeCategoryCountResponse.class, category, builder.count(notice)))
        .where(specification.toPredicate(notice, query, builder))
        .groupBy(category);
    return entityManager.createQuery(query).getResultList();
  }
}
