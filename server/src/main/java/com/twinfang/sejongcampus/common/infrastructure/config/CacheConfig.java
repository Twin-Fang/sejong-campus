package com.twinfang.sejongcampus.common.infrastructure.config;

import org.springframework.cache.annotation.EnableCaching;
import org.springframework.context.annotation.Configuration;

// 트랜잭션보다 바깥에서 돌게 한다. 그래야 커밋한 뒤에 캐시를 비우고, 캐시에 있으면 DB 연결을 잡지 않는다
@Configuration
@EnableCaching(order = 0)
public class CacheConfig {
}
