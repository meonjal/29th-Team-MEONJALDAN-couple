package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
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

/** 명세: packages/design-tokens/components/TopNavBar.md */
@Composable
fun TopNavBar(
    onNotificationTap: () -> Unit,
    onMenuTap: () -> Unit,
    modifier: Modifier = Modifier,
    title: String = "콩닥",
    unreadNotificationCount: Int = 0,
) {
    val titleFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    Row(
        modifier =
            modifier
                .fillMaxWidth()
                .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingCompact),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            text = title,
            fontFamily = titleFont,
            fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
            fontSize = Tokens.fontSizeTitle,
            color = Tokens.colorTextTitle,
        )

        Spacer(modifier = Modifier.weight(1f))

        Row(
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingMd),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Box(
                modifier =
                    Modifier
                        .size(Tokens.spacingLg)
                        .semantics {
                            contentDescription =
                                if (unreadNotificationCount > 0) {
                                    "알림, 미읽음 ${unreadNotificationCount}건"
                                } else {
                                    "알림"
                                }
                        }.clickable(role = Role.Button, onClick = onNotificationTap),
                contentAlignment = Alignment.Center,
            ) {
                BellIcon(modifier = Modifier.size(20.dp))
                if (unreadNotificationCount > 0) {
                    Box(
                        modifier =
                            Modifier
                                .align(Alignment.TopEnd)
                                .offset(x = Tokens.spacingXxs, y = -Tokens.spacingXxs)
                                .size(Tokens.spacingSm)
                                .background(Tokens.colorBadgeUnread, CircleShape),
                    )
                }
            }

            Box(
                modifier =
                    Modifier
                        .size(Tokens.spacingLg)
                        .semantics { contentDescription = "더보기" }
                        .clickable(role = Role.Button, onClick = onMenuTap),
                contentAlignment = Alignment.Center,
            ) {
                MenuIcon(modifier = Modifier.size(20.dp))
            }
        }
    }
}

@Composable
private fun BellIcon(modifier: Modifier = Modifier) {
    Canvas(modifier = modifier) {
        val stroke = Stroke(width = 2.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round)
        val w = size.width
        val h = size.height
        val bellPath =
            Path().apply {
                moveTo(w * 0.22f, h * 0.72f)
                lineTo(w * 0.22f, h * 0.44f)
                cubicTo(w * 0.22f, h * 0.22f, w * 0.34f, h * 0.14f, w * 0.50f, h * 0.14f)
                cubicTo(w * 0.66f, h * 0.14f, w * 0.78f, h * 0.22f, w * 0.78f, h * 0.44f)
                lineTo(w * 0.78f, h * 0.72f)
                lineTo(w * 0.88f, h * 0.80f)
                lineTo(w * 0.12f, h * 0.80f)
                close()
            }
        drawPath(path = bellPath, color = Tokens.colorIconPrimary, style = stroke)
        drawLine(
            color = Tokens.colorIconPrimary,
            start = Offset(w * 0.42f, h * 0.90f),
            end = Offset(w * 0.58f, h * 0.90f),
            strokeWidth = 2.dp.toPx(),
            cap = StrokeCap.Round,
        )
    }
}

@Composable
private fun MenuIcon(modifier: Modifier = Modifier) {
    Canvas(modifier = modifier) {
        val strokeWidth = 2.dp.toPx()
        val w = size.width
        val h = size.height
        listOf(0.24f, 0.50f, 0.76f).forEach { yRatio ->
            drawLine(
                color = Tokens.colorIconPrimary,
                start = Offset(w * 0.14f, h * yRatio),
                end = Offset(w * 0.86f, h * yRatio),
                strokeWidth = strokeWidth,
                cap = StrokeCap.Round,
            )
        }
    }
}
