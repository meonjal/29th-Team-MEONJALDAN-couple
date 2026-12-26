package com.meonjaldan.couple.feature.home

import com.meonjaldan.couple.core.designsystem.components.RecordSheetQuestion
import com.meonjaldan.couple.core.network.generated.apis.QuestionApi
import java.util.UUID

/** 우리 커플의 오늘 질문과 두 사람의 답변 여부. `GET /api/questions/today`의 응답이다. */
data class TodayQuestion(
    val number: Int,
    val content: String,
    val myAnswered: Boolean,
    val partnerAnswered: Boolean,
) {
    /** 내가 아직 답하지 않았으면 답하기, 나만 답했으면 콕 찌르기, 둘 다 답했으면 보러가기. */
    val action: TodayQuestionAction
        get() =
            when {
                !myAnswered -> TodayQuestionAction.Answer
                !partnerAnswered -> TodayQuestionAction.Nudge
                else -> TodayQuestionAction.View
            }

    fun status(partnerName: String): String =
        when {
            !myAnswered && !partnerAnswered -> "아직 아무도 답하지 않았어요"
            !myAnswered -> "$partnerName${if (partnerName.hasFinalConsonant()) "이가" else "가"} 먼저 답했어요!"
            !partnerAnswered -> "$partnerName${if (partnerName.hasFinalConsonant()) "은" else "는"} 아직 고민 중이에요"
            else -> "둘 다 답했어요!"
        }

    fun card(partnerName: String): RecordSheetQuestion =
        RecordSheetQuestion(
            number = number,
            status = status(partnerName),
            content = content,
            actionTitle = action.title,
            actionStyle =
                if (action == TodayQuestionAction.View) {
                    RecordSheetQuestion.ActionStyle.Secondary
                } else {
                    RecordSheetQuestion.ActionStyle.Primary
                },
        )
}

enum class TodayQuestionAction(
    val analyticsValue: String,
    val title: String,
) {
    Answer("answer", "답하기"),
    Nudge("nudge", "콕 찌르기"),
    View("view", "보러가기"),
}

/** 시트의 질문 카드 상태. 불러오지 못하면 카드를 숨기고 나머지 시트는 그대로 쓴다. */
sealed interface TodayQuestionCardState {
    data object Loading : TodayQuestionCardState

    data class Loaded(
        val question: TodayQuestion,
    ) : TodayQuestionCardState

    data object Hidden : TodayQuestionCardState
}

/** 오늘의 질문 조회. 테스트에서 가짜 구현으로 바꿀 수 있게 인터페이스로 둔다. */
fun interface TodayQuestionFetcher {
    suspend fun fetchTodayQuestion(): TodayQuestion
}

/** 미리보기·서버 없는 개발용 어댑터. */
class PreviewTodayQuestionFetcher : TodayQuestionFetcher {
    override suspend fun fetchTodayQuestion(): TodayQuestion =
        TodayQuestion(
            number = 23,
            content = "요즘 나를 가장 설레게 하는 순간은 언제야?",
            myAnswered = false,
            partnerAnswered = true,
        )
}

/**
 * 생성된 네트워크 코드로 user-api를 부르는 어댑터.
 * 로그인 전에는 `X-User-Id` 헤더로 사용자를 구분한다(ADR 0008). 로그인이 생기면 토큰 주입으로 바꾼다.
 */
class ApiTodayQuestionFetcher(
    private val api: QuestionApi,
    private val userId: UUID,
) : TodayQuestionFetcher {
    override suspend fun fetchTodayQuestion(): TodayQuestion {
        val response = api.getTodayQuestion(userId)
        val data = response.body()?.data
        if (!response.isSuccessful || data == null) {
            throw IllegalStateException("오늘의 질문을 불러오지 못했습니다. (HTTP ${response.code()})")
        }
        return TodayQuestion(
            number = data.number,
            content = data.content,
            myAnswered = data.myAnswered,
            partnerAnswered = data.partnerAnswered,
        )
    }
}

/** 사용자 ID가 없어 질문을 부를 수 없을 때 쓴다. 카드는 숨겨진다. */
object UnavailableTodayQuestionFetcher : TodayQuestionFetcher {
    override suspend fun fetchTodayQuestion(): TodayQuestion = throw IllegalStateException("사용자 ID가 없습니다.")
}

/** 마지막 글자가 받침 있는 한글이면 true. "지민" → true, "수지" → false. 한글이 아니면 false. */
internal fun String.hasFinalConsonant(): Boolean {
    val last = lastOrNull() ?: return false
    if (last !in '\uAC00'..'\uD7A3') return false
    return (last.code - 0xAC00) % 28 != 0
}
