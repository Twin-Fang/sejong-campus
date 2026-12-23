package com.twinfang.sejongcampus.eligibility.application.dto.response;

import com.twinfang.sejongcampus.eligibility.core.Eligibility;
import com.twinfang.sejongcampus.eligibility.core.Verdict;
import java.util.List;

public record EligibilityResponse(boolean saved, boolean analyzed, Verdict verdict, List<Eligibility.Program> programs) {
}
