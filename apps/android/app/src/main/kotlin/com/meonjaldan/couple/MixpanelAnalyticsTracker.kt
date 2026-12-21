package com.meonjaldan.couple

import android.content.Context
import com.meonjaldan.couple.feature.home.AnalyticsTracker
import com.mixpanel.android.mpmetrics.MixpanelAPI
import org.json.JSONObject

/**
 * Mixpanel Android SDK 기반 분석 트래커.
 * 토큰이 비어 있으면 SDK를 초기화하지 않고 안전하게 No-op으로 동작한다.
 */
class MixpanelAnalyticsTracker(
    context: Context,
    token: String,
) : AnalyticsTracker {
    private val mixpanel: MixpanelAPI? =
        token
            .trim()
            .takeIf { it.isNotEmpty() }
            ?.let { MixpanelAPI.getInstance(context.applicationContext, it, false) }

    override fun track(
        event: String,
        properties: Map<String, String>,
    ) {
        val client = mixpanel ?: return
        val json = JSONObject()
        properties.forEach { (key, value) -> json.put(key, value) }
        client.track(event, json)
    }
}
