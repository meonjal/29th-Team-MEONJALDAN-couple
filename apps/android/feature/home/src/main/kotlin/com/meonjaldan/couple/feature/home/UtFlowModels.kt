package com.meonjaldan.couple.feature.home

import androidx.annotation.DrawableRes
import com.meonjaldan.couple.core.designsystem.R

enum class HomeVariant(
    val label: String,
) {
    VariantA("시안 A"),
    VariantB("시안 B"),
}

enum class VariantBRecordFilter(
    val label: String,
    val limit: Int?,
) {
    Zero("0개", 0),
    One("1개", 1),
    Three("3개", 3),
    All("전체", null),
}

enum class UtRecordCategory(
    val label: String,
    @param:DrawableRes val iconRes: Int,
) {
    Photo("사진", R.drawable.ic_record_camera),
    Text("글", R.drawable.ic_record_write),
    Voice("음성", R.drawable.ic_record_voice),
    Question("오늘의 질문", R.drawable.ic_record_question),
}

enum class AttachmentCharacterType(
    val displayName: String,
    val typeLabel: String,
    val headline: String,
    val description: String,
    val tags: List<String>,
) {
    Rabbit(
        displayName = "토끼",
        typeLabel = "불안형",
        headline = "애정 확인이 필요한 토끼",
        description =
            "연인의 작은 변화에도 민감하게 반응하고, 자주 마음을 확인받을 때 가장 안심하는 다정한 스타일이에요.",
        tags = listOf("#자주 확인받고 싶어", "#섬세한 마음", "#진심 표현"),
    ),
    Bear(
        displayName = "곰",
        typeLabel = "안정형",
        headline = "든든하고 편안한 곰",
        description =
            "말하지 않아도 서로를 믿고, 갈등이 생겨도 차분하게 대화로 풀어가는 안정적인 연애 스타일이에요.",
        tags = listOf("#차분한 신뢰", "#따뜻한 배려", "#편안한 연애"),
    ),
    Cat(
        displayName = "고양이",
        typeLabel = "회피형",
        headline = "나만의 시간이 소중한 고양이",
        description =
            "서로의 독립적인 공간을 존중할 때 가장 편안함을 느끼고, 속깊은 애정을 조용히 간직하는 스타일이에요.",
        tags = listOf("#나만의 시간", "#적당한 거리감", "#속깊은 애정"),
    ),
    Dog(
        displayName = "강아지",
        typeLabel = "표현형",
        headline = "솔직하고 다정한 강아지",
        description =
            "사랑한다는 말도 서운한 마음도 아낌없이 솔직하게 표현하며 연인에게 따뜻한 에너지를 주는 스타일이에요.",
        tags = listOf("#직진 애정표현", "#솔직한 대화", "#깜짝 선물"),
    ),
}

data class OnboardingSurveyOption(
    val text: String,
    val type: AttachmentCharacterType,
)

data class OnboardingSurveyQuestion(
    val number: Int,
    val question: String,
    val options: List<OnboardingSurveyOption>,
    val weight: Int = 1,
)

data class OnboardingResult(
    val primaryType: AttachmentCharacterType,
    val percentages: Map<AttachmentCharacterType, Int>,
    val primaryPercent: Int,
)

fun calculateOnboardingResult(
    answers: Map<Int, AttachmentCharacterType>,
    questions: List<OnboardingSurveyQuestion> = UtSampleData.onboardingQuestions,
): OnboardingResult {
    val scores = AttachmentCharacterType.entries.associateWith { 0 }.toMutableMap()
    val lastAnsweredIndex = AttachmentCharacterType.entries.associateWith { -1 }.toMutableMap()

    questions.forEachIndexed { index, question ->
        val selected = answers[index] ?: return@forEachIndexed
        scores[selected] = (scores[selected] ?: 0) + question.weight
        lastAnsweredIndex[selected] = index
    }

    val totalScore = scores.values.sum()
    val winner =
        if (totalScore == 0) {
            AttachmentCharacterType.Rabbit
        } else {
            AttachmentCharacterType.entries.maxWith(
                compareBy<AttachmentCharacterType> { scores[it] ?: 0 }
                    .thenBy { lastAnsweredIndex[it] ?: -1 },
            )
        }

    val percentages =
        AttachmentCharacterType.entries.associateWith { type ->
            if (totalScore == 0) {
                if (type == AttachmentCharacterType.Rabbit) 100 else 0
            } else {
                ((scores[type] ?: 0) * 100) / totalScore
            }
        }

    return OnboardingResult(
        primaryType = winner,
        percentages = percentages,
        primaryPercent = percentages[winner] ?: 0,
    )
}

enum class UtPhotoAsset(
    @param:DrawableRes val drawableRes: Int,
    val label: String,
) {
    Date(R.drawable.ut_date, "데이트"),
    Hill(R.drawable.ut_hill, "초록 언덕"),
    Sheep(R.drawable.ut_sheep, "초원 산책"),
}

data class UtQuestionComment(
    val id: String,
    val authorName: String,
    val text: String,
    val timestampLabel: String,
)

data class UtDiaryDay(
    val dayOfWeek: String,
    val dayOfMonth: Int,
)

data class UtDiaryRecord(
    val id: String,
    val authorName: String,
    val isMine: Boolean,
    val category: UtRecordCategory,
    val title: String,
    val body: String,
    val emotionTags: List<String>,
    val timestampLabel: String,
    val photoResIds: List<Int> = emptyList(),
    val locationLabel: String? = null,
    val timeText: String = "방금",
    val dayOfMonth: Int = UtSampleData.DEFAULT_DIARY_DAY,
    val voiceDuration: String? = null,
    val questionNumber: Int? = null,
    val partnerAnswerPreview: String? = null,
)

sealed interface UtActiveSheet {
    data object None : UtActiveSheet

    data class RecordDetail(
        val record: UtDiaryRecord,
    ) : UtActiveSheet

    data object QuestionAnswer : UtActiveSheet

    data object QuestionReveal : UtActiveSheet

    data object PhotoCompose : UtActiveSheet

    data object Settings : UtActiveSheet
}

object UtSampleData {
    const val PARTNER_NAME: String = "수지"
    const val MY_NAME: String = "짱구"
    const val DEFAULT_DIARY_DAY: Int = 6
    const val PARTNER_TODAY_ANSWER: String =
        "퇴근하고 너 만나러 가는 지하철 안! 창문에 비친 내 얼굴이 웃고 있어서 깜짝 놀랐잖아 ㅋㅋ"

    val reactionChips: List<String> =
        listOf(
            "❤️ 설레",
            "😆 웃겨",
            "🥹 감동",
            "😊 좋아",
            "😡 화나",
        )

    val diaryDays: List<UtDiaryDay> =
        listOf(
            UtDiaryDay("일", 1),
            UtDiaryDay("월", 2),
            UtDiaryDay("화", 3),
            UtDiaryDay("수", 4),
            UtDiaryDay("목", 5),
            UtDiaryDay("금", 6),
            UtDiaryDay("토", 7),
        )

    val onboardingQuestions: List<OnboardingSurveyQuestion> =
        listOf(
            OnboardingSurveyQuestion(
                number = 1,
                question = "연인의 답장이\n3시간째 없을 때 나는?",
                options =
                    listOf(
                        OnboardingSurveyOption("무슨 일 있나 대화창을 자꾸 열어본다", AttachmentCharacterType.Rabbit),
                        OnboardingSurveyOption("바쁜가 보다 하고 내 할 일을 한다", AttachmentCharacterType.Bear),
                        OnboardingSurveyOption("나도 천천히 답하면 되니 오히려 편하다", AttachmentCharacterType.Cat),
                        OnboardingSurveyOption("보고 싶다고 하나 더 보낸다", AttachmentCharacterType.Dog),
                    ),
            ),
            OnboardingSurveyQuestion(
                number = 2,
                question = "연인이 이성 친구와\n밥을 먹는다고 하면?",
                options =
                    listOf(
                        OnboardingSurveyOption("누구인지, 언제 끝나는지 궁금하다", AttachmentCharacterType.Rabbit),
                        OnboardingSurveyOption("맛있게 먹고 오라고 한다", AttachmentCharacterType.Bear),
                        OnboardingSurveyOption("신경 쓰이지만 괜찮은 척한다", AttachmentCharacterType.Cat),
                        OnboardingSurveyOption("질투 난다고 솔직하게 말한다", AttachmentCharacterType.Dog),
                    ),
            ),
            OnboardingSurveyQuestion(
                number = 3,
                question = "다툰 직후\n나는 어떻게 할까?",
                options =
                    listOf(
                        OnboardingSurveyOption("멀어질까 봐 당장 풀고 싶다", AttachmentCharacterType.Rabbit),
                        OnboardingSurveyOption("서로 진정한 뒤 차분히 이야기한다", AttachmentCharacterType.Bear),
                        OnboardingSurveyOption("일단 자리를 피하고 혼자 있고 싶다", AttachmentCharacterType.Cat),
                        OnboardingSurveyOption("서운한 점을 그 자리에서 다 말한다", AttachmentCharacterType.Dog),
                    ),
            ),
            OnboardingSurveyQuestion(
                number = 4,
                question = "연인에게 서운한 일이\n생겼을 때 나는?",
                options =
                    listOf(
                        OnboardingSurveyOption("알아줄 때까지 은근히 티를 낸다", AttachmentCharacterType.Rabbit),
                        OnboardingSurveyOption("그럴 수 있지 하고 넘긴다", AttachmentCharacterType.Bear),
                        OnboardingSurveyOption("말하지 않고 혼자 삭인다", AttachmentCharacterType.Cat),
                        OnboardingSurveyOption("나 이거 서운했다고 바로 말한다", AttachmentCharacterType.Dog),
                    ),
            ),
            OnboardingSurveyQuestion(
                number = 5,
                question = "연인이 주말에\n혼자 쉬고 싶다고 하면?",
                options =
                    listOf(
                        OnboardingSurveyOption("내가 뭘 잘못했나 생각한다", AttachmentCharacterType.Rabbit),
                        OnboardingSurveyOption("푹 쉬라고 하고 나도 쉰다", AttachmentCharacterType.Bear),
                        OnboardingSurveyOption("나도 혼자 있을 수 있어 내심 반갑다", AttachmentCharacterType.Cat),
                        OnboardingSurveyOption("쉬는 동안에도 사랑한다고 남긴다", AttachmentCharacterType.Dog),
                    ),
            ),
            OnboardingSurveyQuestion(
                number = 6,
                question = "사랑한다는 말을\n들으면 나는?",
                options =
                    listOf(
                        OnboardingSurveyOption("얼마나 사랑하는지 한 번 더 묻는다", AttachmentCharacterType.Rabbit),
                        OnboardingSurveyOption("웃으면서 나도 그렇다고 한다", AttachmentCharacterType.Bear),
                        OnboardingSurveyOption("쑥스러워서 말을 돌린다", AttachmentCharacterType.Cat),
                        OnboardingSurveyOption("두 배로 크게 돌려준다", AttachmentCharacterType.Dog),
                    ),
            ),
            OnboardingSurveyQuestion(
                number = 7,
                question = "기념일이\n다가오면 나는?",
                options =
                    listOf(
                        OnboardingSurveyOption("기억하고 있는지 슬쩍 떠본다", AttachmentCharacterType.Rabbit),
                        OnboardingSurveyOption("같이 맛있는 걸 먹으면 충분하다", AttachmentCharacterType.Bear),
                        OnboardingSurveyOption("거창한 이벤트는 조금 부담스럽다", AttachmentCharacterType.Cat),
                        OnboardingSurveyOption("편지와 깜짝 선물을 준비한다", AttachmentCharacterType.Dog),
                    ),
            ),
            OnboardingSurveyQuestion(
                number = 8,
                question = "연애할 때\n가장 나다운 말은?",
                options =
                    listOf(
                        OnboardingSurveyOption("자주 확인받아야 마음이 놓여", AttachmentCharacterType.Rabbit),
                        OnboardingSurveyOption("말하지 않아도 믿으니까 괜찮아", AttachmentCharacterType.Bear),
                        OnboardingSurveyOption("나만의 시간이 꼭 필요해", AttachmentCharacterType.Cat),
                        OnboardingSurveyOption("마음은 표현해야 알 수 있어", AttachmentCharacterType.Dog),
                    ),
                weight = 2,
            ),
        )

    fun defaultRecords(): List<UtDiaryRecord> =
        listOf(
            UtDiaryRecord(
                id = "diary-2026-12-06-question",
                authorName = "$MY_NAME & $PARTNER_NAME",
                isMine = false,
                category = UtRecordCategory.Question,
                title = "Q. 상대방의 첫인상은?",
                body = "웃는 얼굴이 너무 따뜻해서 첫눈에 반했어!",
                partnerAnswerPreview = "조금 쑥스러워하는 모습이 귀엽고 다정해 보였어.",
                emotionTags = listOf("추억", "설렘"),
                timestampLabel = "오늘 00:00",
                timeText = "00:00",
                dayOfMonth = DEFAULT_DIARY_DAY,
                questionNumber = 22,
            ),
            UtDiaryRecord(
                id = "diary-2026-12-20",
                authorName = MY_NAME,
                isMine = true,
                category = UtRecordCategory.Photo,
                title = "오늘 데이트",
                body = "골목길 걷다가 분위기 너무 좋아서 바로 찍었어!",
                emotionTags = listOf("설렘", "데이트"),
                timestampLabel = "오늘 15:42",
                photoResIds = listOf(R.drawable.ut_date),
                locationLabel = "동네 골목",
                timeText = "15:42",
                dayOfMonth = DEFAULT_DIARY_DAY,
            ),
            UtDiaryRecord(
                id = "diary-2026-12-06-strip",
                authorName = "$MY_NAME & $PARTNER_NAME",
                isMine = false,
                category = UtRecordCategory.Photo,
                title = "얘 너 닮았어",
                body = "초원에서 본 양이랑 파란 하늘 언덕까지 완벽했던 하루!",
                emotionTags = listOf("귀여움", "산책"),
                timestampLabel = "오늘 16:10",
                photoResIds = listOf(R.drawable.ut_sheep, R.drawable.ut_hill),
                locationLabel = "동네 골목",
                timeText = "16:10",
                dayOfMonth = DEFAULT_DIARY_DAY,
            ),
            UtDiaryRecord(
                id = "diary-2026-12-05-voice",
                authorName = PARTNER_NAME,
                isMine = false,
                category = UtRecordCategory.Voice,
                title = "자기 전 24초 음성",
                body = "목소리 듣고 싶어서 짧게 남겼어. 잘 자고 내일 봐!",
                emotionTags = listOf("설렘"),
                timestampLabel = "어제 23:15",
                timeText = "23:15",
                dayOfMonth = 5,
                voiceDuration = "0:24",
            ),
            UtDiaryRecord(
                id = "diary-2026-12-04-text",
                authorName = PARTNER_NAME,
                isMine = false,
                category = UtRecordCategory.Text,
                title = "퇴근길 짧은 편지",
                body = "오늘 하루도 고생 많았어. 주말에 우리 맛있는 거 먹으러 가자!",
                emotionTags = listOf("고마움", "응원"),
                timestampLabel = "12월 4일 19:20",
                timeText = "19:20",
                dayOfMonth = 4,
            ),
        )
}
