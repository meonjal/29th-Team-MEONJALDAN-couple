package com.meonjaldan.couple.core.network.generated.apis

import com.meonjaldan.couple.core.network.generated.infrastructure.CollectionFormats.*
import retrofit2.http.*
import retrofit2.Response
import okhttp3.RequestBody
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

import com.meonjaldan.couple.core.network.generated.models.ApiErrorResponse
import com.meonjaldan.couple.core.network.generated.models.TodayQuestionApiResponse

interface QuestionApi {
    /**
     * GET api/questions/today
     * 오늘의 질문 조회
     * 요청한 사용자 커플의 오늘(KST) 질문과 두 사람의 답변 여부를 돌려줍니다. 오늘 배정한 질문이 없으면 다음 순서의 질문을 배정해 돌려주므로, 같은 날에는 몇 번 호출해도 같은 질문입니다. X-User-Id 헤더가 필요합니다.
     * Responses:
     *  - 200: 
     *  - 400: 사용자 식별자 없음 또는 형식 오류
     *  - 404: 사용자, 커플 또는 남은 질문 없음
     *  - 503: DB 연결 불가
     *
     * @param xUserId 로그인 전 임시 사용자 식별자(UUID). ADR 0008
     * @return [TodayQuestionApiResponse]
     */
    @GET("api/questions/today")
    suspend fun getTodayQuestion(@Header("X-User-Id") xUserId: java.util.UUID): Response<TodayQuestionApiResponse>

}
