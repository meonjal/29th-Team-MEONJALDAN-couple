package com.meonjaldan.couple.feature.home

import androidx.annotation.DrawableRes
import com.meonjaldan.couple.core.designsystem.R
import com.meonjaldan.couple.core.designsystem.components.CoupleToastStyle
import com.meonjaldan.couple.core.network.generated.apis.EmotionApi
import com.meonjaldan.couple.core.network.generated.models.EmotionItemResponse
import com.meonjaldan.couple.core.network.generated.models.SendEmotionRequest
import java.time.OffsetDateTime
import java.util.UUID

enum class EmotionType(
    val apiValue: String,
    val label: String,
    val emoji: String,
    val analyticsValue: String,
    @param:DrawableRes val iconRes: Int,
) {
    LOVE("LOVE", "사랑해", "😍", "love", R.drawable.ic_emotion_love),
    MISS_YOU("MISS_YOU", "보고싶어", "🥺", "miss_you", R.drawable.ic_emotion_miss_you),
    SORRY("SORRY", "미안해", "😢", "sorry", R.drawable.ic_emotion_sorry),
    UPSET("UPSET", "속상해", "😤", "upset", R.drawable.ic_emotion_upset),
    ;

    fun displayLabel(receivedType: EmotionType?): String = if (receivedType == this) "나도 $label" else label

    val accessibilityLabel: String get() = "$label 보내기"
}

data class EmotionItem(
    val id: UUID,
    val type: EmotionType,
    val senderId: UUID,
    val replyToId: UUID?,
    val createdAt: OffsetDateTime,
    val readAt: OffsetDateTime?,
) {
    val isUnread: Boolean get() = readAt == null

    fun markedRead(at: OffsetDateTime = OffsetDateTime.now()): EmotionItem =
        if (readAt != null) this else copy(readAt = at)
}

data class LatestEmotions(
    val latestReceived: EmotionItem?,
    val latestSent: EmotionItem?,
)

sealed interface EmotionCallState {
    data object Closed : EmotionCallState

    data object Send : EmotionCallState

    data class Sent(
        val type: EmotionType,
    ) : EmotionCallState

    data class ReceivedCall(
        val received: EmotionItem,
    ) : EmotionCallState

    val isPresented: Boolean get() = this !is Closed
}

enum class EmotionSendSource(
    val analyticsValue: String,
) {
    CallSend("call_send"),
    CallReply("call_reply"),
    ReplySheet("reply_sheet"),
}

enum class EmotionCallCloseMethod(
    val analyticsValue: String,
) {
    Button("button"),
    Back("back"),
}

data class HomeToast(
    val id: UUID = UUID.randomUUID(),
    val message: String,
    val style: CoupleToastStyle,
)

sealed interface HomeBubbleContent {
    data class ReceivedEmotion(
        val emotion: EmotionItem,
        val message: String,
        val ctaLabel: String,
    ) : HomeBubbleContent

    data class RepliedEmotion(
        val message: String,
    ) : HomeBubbleContent

    data class Highlight(
        val highlight: HomeHighlight,
    ) : HomeBubbleContent
}

/** 감정 조회·전송·확인. 테스트에서 가짜 구현으로 바꿀 수 있게 인터페이스로 둔다. */
interface EmotionRepository {
    suspend fun fetchLatestEmotions(): LatestEmotions

    suspend fun sendEmotion(
        type: EmotionType,
        replyToId: UUID? = null,
    ): EmotionItem

    suspend fun markEmotionRead(id: UUID): EmotionItem
}

/** 미리보기·서버 없는 개발용 어댑터. */
class PreviewEmotionRepository(
    private val latest: LatestEmotions = LatestEmotions(latestReceived = null, latestSent = null),
) : EmotionRepository {
    override suspend fun fetchLatestEmotions(): LatestEmotions = latest

    override suspend fun sendEmotion(
        type: EmotionType,
        replyToId: UUID?,
    ): EmotionItem =
        EmotionItem(
            id = UUID.randomUUID(),
            type = type,
            senderId = UUID.randomUUID(),
            replyToId = replyToId,
            createdAt = OffsetDateTime.now(),
            readAt = null,
        )

    override suspend fun markEmotionRead(id: UUID): EmotionItem =
        EmotionItem(
            id = id,
            type = latest.latestReceived?.type ?: EmotionType.LOVE,
            senderId = latest.latestReceived?.senderId ?: UUID.randomUUID(),
            replyToId = null,
            createdAt = latest.latestReceived?.createdAt ?: OffsetDateTime.now(),
            readAt = OffsetDateTime.now(),
        )
}

/** 생성된 네트워크 코드로 user-api의 `/api/emotions`를 부르는 어댑터(ADR 0008). */
class ApiEmotionRepository(
    private val api: EmotionApi,
    private val userId: UUID,
) : EmotionRepository {
    override suspend fun fetchLatestEmotions(): LatestEmotions {
        val response = api.getLatestEmotion(userId)
        val data = response.body()?.data
        if (!response.isSuccessful || data == null) {
            throw IllegalStateException("최신 감정을 불러오지 못했습니다. (HTTP ${response.code()})")
        }
        return LatestEmotions(
            latestReceived = data.latestReceived?.toDomain(),
            latestSent = data.latestSent?.toDomain(),
        )
    }

    override suspend fun sendEmotion(
        type: EmotionType,
        replyToId: UUID?,
    ): EmotionItem {
        val request = SendEmotionRequest(type = type.toRequestType(), replyToId = replyToId)
        val response = api.sendEmotion(userId, request)
        val data = response.body()?.data
        if (!response.isSuccessful || data == null) {
            throw IllegalStateException("마음을 보내지 못했습니다. (HTTP ${response.code()})")
        }
        return data.toDomain()
    }

    override suspend fun markEmotionRead(id: UUID): EmotionItem {
        val response = api.readEmotion(userId, id)
        val data = response.body()?.data
        if (!response.isSuccessful || data == null) {
            throw IllegalStateException("감정 확인 처리에 실패했습니다. (HTTP ${response.code()})")
        }
        return data.toDomain()
    }
}

/** 사용자 ID가 없어 감정 API를 부를 수 없을 때 쓴다. */
object UnavailableEmotionRepository : EmotionRepository {
    override suspend fun fetchLatestEmotions(): LatestEmotions = throw IllegalStateException("사용자 ID가 없습니다.")

    override suspend fun sendEmotion(
        type: EmotionType,
        replyToId: UUID?,
    ): EmotionItem = throw IllegalStateException("사용자 ID가 없습니다.")

    override suspend fun markEmotionRead(id: UUID): EmotionItem = throw IllegalStateException("사용자 ID가 없습니다.")
}

private fun EmotionItemResponse.toDomain(): EmotionItem =
    EmotionItem(
        id = id,
        type =
            when (type) {
                EmotionItemResponse.Type.LOVE -> EmotionType.LOVE
                EmotionItemResponse.Type.MISS_YOU -> EmotionType.MISS_YOU
                EmotionItemResponse.Type.SORRY -> EmotionType.SORRY
                EmotionItemResponse.Type.UPSET -> EmotionType.UPSET
            },
        senderId = senderId,
        replyToId = replyToId,
        createdAt = createdAt,
        readAt = readAt,
    )

private fun EmotionType.toRequestType(): SendEmotionRequest.Type =
    when (this) {
        EmotionType.LOVE -> SendEmotionRequest.Type.LOVE
        EmotionType.MISS_YOU -> SendEmotionRequest.Type.MISS_YOU
        EmotionType.SORRY -> SendEmotionRequest.Type.SORRY
        EmotionType.UPSET -> SendEmotionRequest.Type.UPSET
    }
