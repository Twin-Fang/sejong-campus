package com.twinfang.sejongcampus.evaluation.core;

import com.twinfang.sejongcampus.academic.core.Term;
import java.time.LocalDate;
import java.util.List;

// 학교가 연 강의평가 기간. 기간이 아니면 open이 false이고 courses가 비어 있다
public record EvaluationTerm(boolean open, Term term, LocalDate from, LocalDate to, List<EvaluationCourse> courses) {
}
