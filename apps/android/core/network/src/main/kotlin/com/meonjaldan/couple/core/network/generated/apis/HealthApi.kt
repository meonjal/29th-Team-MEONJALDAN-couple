package com.meonjaldan.couple.core.network.generated.apis

import com.meonjaldan.couple.core.network.generated.infrastructure.CollectionFormats.*
import retrofit2.http.*
import retrofit2.Response
import okhttp3.RequestBody
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

import com.meonjaldan.couple.core.network.generated.models.ApiErrorResponse
import com.meonjaldan.couple.core.network.generated.models.DeploymentResponseDto
import com.meonjaldan.couple.core.network.generated.models.HealthResponseDto

interface HealthApi {
    /**
     * GET api/test
     * 배포 버전 및 DB 연결 확인
     * DB 연결을 확인한 뒤 실행 중인 빌드의 커밋을 반환합니다. 빌드 식별자가 없거나 유효하지 않으면 revision은 local입니다. 응답은 최상위 status와 revision으로 구성됩니다.
     * Responses:
     *  - 200: 실행 중인 빌드와 연결 상태
     *  - 503: DB 연결 불가
     *
     * @return [DeploymentResponseDto]
     */
    @GET("api/test")
    suspend fun getDeploymentStatus(): Response<DeploymentResponseDto>

    /**
     * GET api/health
     * 서버 실행 상태 확인
     * 프로세스가 HTTP 요청에 응답하는지 확인합니다. 데이터베이스 연결 상태가 필요하면 GET /api/ready를 사용하세요.
     * Responses:
     *  - 200: 서버가 실행 중입니다.
     *
     * @return [HealthResponseDto]
     */
    @GET("api/health")
    suspend fun getHealth(): Response<HealthResponseDto>

    /**
     * GET api/ready
     * 데이터베이스 연결 확인
     * 애플리케이션의 연결 풀에서 DB 요청을 처리할 수 있는지 확인합니다. 성공하면 최상위 status가 ok이고 연결할 수 없으면 503을 반환합니다.
     * Responses:
     *  - 200: DB에 연결할 수 있습니다.
     *  - 503: DB 연결 불가
     *
     * @return [HealthResponseDto]
     */
    @GET("api/ready")
    suspend fun getReadiness(): Response<HealthResponseDto>

}
