package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.R
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily

/** 명세: packages/design-tokens/components/CoupleToast.md */
enum class CoupleToastStyle {
    Success,
    Error,
}

@Composable
fun CoupleToast(
    message: String,
    style: CoupleToastStyle = CoupleToastStyle.Success,
    modifier: Modifier = Modifier,
) {
    val font = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val pillShape = RoundedCornerShape(Tokens.radiusFull)

    Row(
        modifier =
            modifier
                .shadow(
                    elevation = 4.dp,
                    shape = pillShape,
                    ambientColor = Tokens.colorShadowBubble,
                    spotColor = Tokens.colorShadowBubble,
                ).clip(pillShape)
                .background(Tokens.colorBgToast)
                .padding(horizontal = Tokens.spacingMd, vertical = Tokens.spacingCompact),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
    ) {
        if (style == CoupleToastStyle.Success) {
            Image(
                painter = painterResource(R.drawable.ic_check_circle),
                contentDescription = null,
                modifier = Modifier.size(18.dp),
            )
        } else {
            Box(
                modifier =
                    Modifier
                        .size(18.dp)
                        .background(Tokens.colorStatusDanger, CircleShape),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = "!",
                    fontFamily = font,
                    fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                    fontSize = Tokens.fontSizeCaption,
                    color = Tokens.colorTextInverse,
                )
            }
        }

        Text(
            text = message,
            fontFamily = font,
            fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
            fontSize = Tokens.fontSizeSubhead,
            color = Tokens.colorTextInverse,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}
