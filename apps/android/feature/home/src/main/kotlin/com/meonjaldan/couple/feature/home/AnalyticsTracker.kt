package com.meonjaldan.couple.feature.home

/**
 * 홈 피처의 제품 분석 이벤트 추상화.
 * 실제 SDK(Mixpanel 등)는 :app 모듈에서 구현해 주입한다.
 */
interface AnalyticsTracker {
    fun track(
        event: String,
        properties: Map<String, String> = emptyMap(),
    )
}

/** 토큰이 없거나 테스트 환경에서 안전하게 아무 동작도 하지 않는 기본 구현. */
object NoopAnalyticsTracker : AnalyticsTracker {
    override fun track(
        event: String,
        properties: Map<String, String>,
    ) = Unit
}
