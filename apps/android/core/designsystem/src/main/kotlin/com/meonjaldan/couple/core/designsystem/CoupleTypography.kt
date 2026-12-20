package com.meonjaldan.couple.core.designsystem

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight

/**
 * Figma 홈 시안의 커스텀 폰트 3종을 번들 리소스(`res/font/`)에서 로드한다.
 */
enum class CoupleFontFamily(
    val fontResId: Int,
    val defaultWeight: FontWeight,
) {
    MemomentKkukkukk(R.font.memoment_kkukkukk, FontWeight.Bold),
    GaeguBold(R.font.gaegu_bold, FontWeight.Bold),
    PretendardRegular(R.font.pretendard_regular, FontWeight.Normal),
    PretendardMedium(R.font.pretendard_medium, FontWeight.Medium),
    PretendardSemiBold(R.font.pretendard_semibold, FontWeight.SemiBold),
}

@Composable
fun rememberCoupleFontFamily(family: CoupleFontFamily): FontFamily =
    remember(family) {
        FontFamily(Font(family.fontResId, family.defaultWeight))
    }
