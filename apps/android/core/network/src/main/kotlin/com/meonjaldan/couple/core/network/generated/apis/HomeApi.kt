package com.meonjaldan.couple.core.network.generated.apis

import com.meonjaldan.couple.core.network.generated.infrastructure.CollectionFormats.*
import retrofit2.http.*
import retrofit2.Response
import okhttp3.RequestBody
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

import com.meonjaldan.couple.core.network.generated.models.GetHomeApiResponse

interface HomeApi {
    /**
     * GET api/home
     * 홈 요약 조회
     * 홈 화면에 필요한 커플 이름, 함께한 일수(D+N), 미읽음 알림 개수, 캐릭터 에셋 키, 상대의 최신 미확인 소식 1건을 반환합니다. DB 및 인증 도입 전까지 임시 기본 데이터를 반환합니다.
     * Responses:
     *  - 200: 홈 요약 조회 성공
     *
     * @return [GetHomeApiResponse]
     */
    @GET("api/home")
    suspend fun getHome(): Response<GetHomeApiResponse>

}
