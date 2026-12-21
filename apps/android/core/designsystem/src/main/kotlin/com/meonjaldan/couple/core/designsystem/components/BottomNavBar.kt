package com.meonjaldan.couple.core.designsystem.components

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
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.R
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
                    .clip(RoundedCornerShape(Tokens.radiusFull))
                    .background(Tokens.colorBgMuted)
                    .padding(Tokens.spacingXs),
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            BottomNavTab.entries.forEach { tab ->
                val isSelected = tab == selectedTab
                val iconColor = if (isSelected) Tokens.colorIconPrimary else Tokens.colorIconSecondary
                val textColor = if (isSelected) Tokens.colorTextPrimary else Tokens.colorTextSecondary
                val pillShape = RoundedCornerShape(Tokens.radiusFull)
                val tabModifier =
                    if (isSelected) {
                        Modifier
                            .shadow(
                                elevation = 4.dp,
                                shape = pillShape,
                                ambientColor = Tokens.colorShadowBubble,
                                spotColor = Tokens.colorShadowBubble,
                            ).clip(pillShape)
                            .background(Tokens.colorBgSurface)
                    } else {
                        Modifier
                            .clip(pillShape)
                            .background(Color.Transparent)
                    }

                Column(
                    modifier =
                        tabModifier
                            .defaultMinSize(minWidth = Tokens.spacingXl)
                            .clickable(role = Role.Tab) { onSelectTab(tab) }
                            .padding(horizontal = Tokens.spacingLg, vertical = Tokens.spacingSm),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
                ) {
                    val iconRes =
                        when (tab) {
                            BottomNavTab.Home -> R.drawable.ic_home
                            BottomNavTab.Record -> R.drawable.ic_journal
                        }
                    Icon(
                        painter = painterResource(id = iconRes),
                        contentDescription = null,
                        tint = iconColor,
                        modifier = Modifier.size(22.dp),
                    )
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
                    .size(60.dp)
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
            Icon(
                painter = painterResource(id = R.drawable.ic_draw),
                contentDescription = null,
                tint = Tokens.colorIconInverse,
                modifier = Modifier.size(24.dp),
            )
        }
    }
}
