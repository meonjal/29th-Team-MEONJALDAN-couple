package com.meonjaldan.couple.core.network

import com.meonjaldan.couple.core.network.generated.apis.EmotionApi
import com.meonjaldan.couple.core.network.generated.apis.HealthApi
import com.meonjaldan.couple.core.network.generated.apis.QuestionApi
import com.meonjaldan.couple.core.network.generated.infrastructure.ApiClient

/** 생성된 API 인터페이스를 baseUrl로 묶어 앱에 제공한다. 인증 헤더 등 공통 설정은 여기에 둔다. */
class ApiServices(
    baseUrl: String,
) {
    private val client = ApiClient(baseUrl = baseUrl)

    val health: HealthApi by lazy { client.createService(HealthApi::class.java) }

    val question: QuestionApi by lazy { client.createService(QuestionApi::class.java) }

    val emotion: EmotionApi by lazy { client.createService(EmotionApi::class.java) }
}
