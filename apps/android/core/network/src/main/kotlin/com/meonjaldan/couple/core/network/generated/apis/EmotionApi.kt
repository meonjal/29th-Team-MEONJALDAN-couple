package com.meonjaldan.couple.core.network.generated.apis

import com.meonjaldan.couple.core.network.generated.infrastructure.CollectionFormats.*
import retrofit2.http.*
import retrofit2.Response
import okhttp3.RequestBody
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

import com.meonjaldan.couple.core.network.generated.models.ApiErrorResponse
import com.meonjaldan.couple.core.network.generated.models.EmotionApiResponse
import com.meonjaldan.couple.core.network.generated.models.LatestEmotionApiResponse
import com.meonjaldan.couple.core.network.generated.models.SendEmotionRequest

interface EmotionApi {
    /**
     * GET api/emotions/latest
     * 최신 감정 조회
     * 요청한 사용자가 24시간 이내에 받은 최신 감정과 내가 보낸 최신 감정을 돌려줍니다. X-User-Id 헤더가 필요합니다.
     * Responses:
     *  - 200: 
     *  - 400: 사용자 식별자 없음 또는 형식 오류
     *  - 404: 사용자 또는 커플 없음
     *  - 503: DB 연결 불가
     *
     * @param xUserId 로그인 전 임시 사용자 식별자(UUID). ADR 0008
     * @return [LatestEmotionApiResponse]
     */
    @GET("api/emotions/latest")
    suspend fun getLatestEmotion(@Header("X-User-Id") xUserId: java.util.UUID): Response<LatestEmotionApiResponse>

    /**
     * POST api/emotions/{id}/read
     * 수신 감정 확인(읽음) 처리
     * 상대방에게 받은 감정을 확인(읽음) 처리합니다. 이미 읽은 감정에 다시 호출해도 멱등하게 기존 readAt을 돌려줍니다. X-User-Id 헤더가 필요합니다.
     * Responses:
     *  - 200: 
     *  - 400: 사용자 식별자 오류 또는 경로 UUID 형식 오류
     *  - 404: 사용자, 커플 또는 수신 감정 없음
     *  - 503: DB 연결 불가
     *
     * @param xUserId 로그인 전 임시 사용자 식별자(UUID). ADR 0008
     * @param id 
     * @return [EmotionApiResponse]
     */
    @POST("api/emotions/{id}/read")
    suspend fun readEmotion(@Header("X-User-Id") xUserId: java.util.UUID, @Path("id") id: java.util.UUID): Response<EmotionApiResponse>

    /**
     * POST api/emotions
     * 마음 보내기·답장하기
     * 상대방에게 4종 감정(LOVE, MISS_YOU, SORRY, UPSET) 중 하나를 보냅니다. replyToId를 넣으면 원본 수신 감정도 함께 읽음 처리합니다. X-User-Id 헤더가 필요합니다.
     * Responses:
     *  - 201: 
     *  - 400: 사용자 식별자 오류 또는 입력값 검증 실패
     *  - 404: 사용자, 커플, 상대방 또는 답장 대상 감정 없음
     *  - 503: DB 연결 불가
     *
     * @param xUserId 로그인 전 임시 사용자 식별자(UUID). ADR 0008
     * @param sendEmotionRequest 
     * @return [EmotionApiResponse]
     */
    @POST("api/emotions")
    suspend fun sendEmotion(@Header("X-User-Id") xUserId: java.util.UUID, @Body sendEmotionRequest: SendEmotionRequest): Response<EmotionApiResponse>

}
