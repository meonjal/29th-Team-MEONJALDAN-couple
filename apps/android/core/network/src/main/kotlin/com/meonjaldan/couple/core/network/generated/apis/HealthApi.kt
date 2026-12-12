package com.meonjaldan.couple.core.network.generated.apis

import com.meonjaldan.couple.core.network.generated.infrastructure.CollectionFormats.*
import retrofit2.http.*
import retrofit2.Response
import okhttp3.RequestBody
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

import com.meonjaldan.couple.core.network.generated.models.HealthResponseDto

interface HealthApi {
    /**
     * GET api/health
     * 
     * 
     * Responses:
     *  - 200: 
     *
     * @return [HealthResponseDto]
     */
    @GET("api/health")
    suspend fun getHealth(): Response<HealthResponseDto>

}
