package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBarsPadding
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
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily

/** 명세: packages/design-tokens/components/BottomNavBar.md */
enum class BottomNavTab(
    val title: String,
) {
    Home("홈"),
    Record("기록"),
}

/** 명세: packages/design-tokens/components/BottomNavBar.md */
@Composable
fun BottomNavBar(
    selectedTab: BottomNavTab = BottomNavTab.Home,
    onSelectTab: (BottomNavTab) -> Unit,
    onFabTap: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val labelFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val gradient =
        Brush.verticalGradient(
            colors =
                listOf(
                    Tokens.colorBgNavFade.copy(alpha = 0.66f),
                    Tokens.colorBgNavFade,
                ),
        )

    Row(
        modifier =
            modifier
                .fillMaxWidth()
                .background(gradient)
                .navigationBarsPadding()
                .padding(
                    start = Tokens.spacingMl,
                    end = Tokens.spacingMl,
                    top = Tokens.spacingCompact,
                    bottom = Tokens.spacingMd,
                ),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Row(
            modifier =
                Modifier
                    .shadow(
                        elevation = 6.dp,
                        shape = RoundedCornerShape(Tokens.radiusFull),
                        ambientColor = Tokens.colorShadowBubble,
                        spotColor = Tokens.colorShadowBubble,
                    ).clip(RoundedCornerShape(Tokens.radiusFull))
                    .background(Tokens.colorBgSurface)
                    .padding(horizontal = Tokens.spacingXl, vertical = Tokens.spacingCompact),
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingXl),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            BottomNavTab.entries.forEach { tab ->
                val isSelected = tab == selectedTab
                val iconColor = if (isSelected) Tokens.colorIconPrimary else Tokens.colorIconSecondary
                val textColor = if (isSelected) Tokens.colorTextPrimary else Tokens.colorTextSecondary
                Column(
                    modifier =
                        Modifier
                            .defaultMinSize(minWidth = Tokens.spacingXl)
                            .clickable(role = Role.Tab) { onSelectTab(tab) },
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
                ) {
                    when (tab) {
                        BottomNavTab.Home -> HomeTabIcon(color = iconColor, modifier = Modifier.size(20.dp))
                        BottomNavTab.Record -> RecordTabIcon(color = iconColor, modifier = Modifier.size(20.dp))
                    }
                    Text(
                        text = tab.title,
                        fontFamily = labelFont,
                        fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                        fontSize = Tokens.fontSizeXs,
                        color = textColor,
                    )
                }
            }
        }

        Spacer(modifier = Modifier.weight(1f))

        Box(
            modifier =
                Modifier
                    .size(56.dp)
                    .shadow(
                        elevation = 6.dp,
                        shape = CircleShape,
                        ambientColor = Tokens.colorShadowBubble,
                        spotColor = Tokens.colorShadowBubble,
                    ).clip(CircleShape)
                    .background(Tokens.colorBgInverse)
                    .semantics { contentDescription = "기록 추가" }
                    .clickable(role = Role.Button, onClick = onFabTap),
            contentAlignment = Alignment.Center,
        ) {
            PlusIcon(color = Tokens.colorIconInverse, modifier = Modifier.size(22.dp))
        }
    }
}

@Composable
private fun HomeTabIcon(
    color: Color,
    modifier: Modifier = Modifier,
) {
    Canvas(modifier = modifier) {
        val stroke = Stroke(width = 2.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round)
        val w = size.width
        val h = size.height
        val path =
            Path().apply {
                moveTo(w * 0.14f, h * 0.48f)
                lineTo(w * 0.50f, h * 0.16f)
                lineTo(w * 0.86f, h * 0.48f)
                lineTo(w * 0.80f, h * 0.48f)
                lineTo(w * 0.80f, h * 0.84f)
                lineTo(w * 0.20f, h * 0.84f)
                lineTo(w * 0.20f, h * 0.48f)
                close()
            }
        drawPath(path = path, color = color, style = stroke)
    }
}

@Composable
private fun RecordTabIcon(
    color: Color,
    modifier: Modifier = Modifier,
) {
    Canvas(modifier = modifier) {
        val stroke = Stroke(width = 2.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round)
        val w = size.width
        val h = size.height
        drawRoundRect(
            color = color,
            topLeft = Offset(w * 0.20f, h * 0.14f),
            size =
                androidx.compose.ui.geometry
                    .Size(w * 0.60f, h * 0.72f),
            cornerRadius =
                androidx.compose.ui.geometry
                    .CornerRadius(3.dp.toPx(), 3.dp.toPx()),
            style = stroke,
        )
        drawLine(
            color = color,
            start = Offset(w * 0.34f, h * 0.40f),
            end = Offset(w * 0.66f, h * 0.40f),
            strokeWidth = 1.8.dp.toPx(),
            cap = StrokeCap.Round,
        )
        drawLine(
            color = color,
            start = Offset(w * 0.34f, h * 0.60f),
            end = Offset(w * 0.58f, h * 0.60f),
            strokeWidth = 1.8.dp.toPx(),
            cap = StrokeCap.Round,
        )
    }
}

@Composable
private fun PlusIcon(
    color: Color,
    modifier: Modifier = Modifier,
) {
    Canvas(modifier = modifier) {
        val strokeWidth = 2.4.dp.toPx()
        val w = size.width
        val h = size.height
        drawLine(
            color = color,
            start = Offset(w * 0.50f, h * 0.16f),
            end = Offset(w * 0.50f, h * 0.84f),
            strokeWidth = strokeWidth,
            cap = StrokeCap.Round,
        )
        drawLine(
            color = color,
            start = Offset(w * 0.16f, h * 0.50f),
            end = Offset(w * 0.84f, h * 0.50f),
            strokeWidth = strokeWidth,
            cap = StrokeCap.Round,
        )
    }
}
