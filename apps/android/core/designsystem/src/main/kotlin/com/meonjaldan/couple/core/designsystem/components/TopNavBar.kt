package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.Image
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
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.R
import com.meonjaldan.couple.core.designsystem.generated.Tokens

/** 명세: packages/design-tokens/components/TopNavBar.md */
@Composable
fun TopNavBar(
    onNotificationTap: () -> Unit,
    onMenuTap: () -> Unit,
    modifier: Modifier = Modifier,
    title: String = "콩닥",
    unreadNotificationCount: Int = 0,
) {
    Row(
        modifier =
            modifier
                .fillMaxWidth()
                .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingCompact),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Image(
            painter = painterResource(id = R.drawable.ic_logo),
            contentDescription = title,
            modifier = Modifier.size(40.dp),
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
                Icon(
                    painter = painterResource(id = R.drawable.ic_paw_alarm),
                    contentDescription = null,
                    tint = Tokens.colorIconDisabled,
                    modifier = Modifier.size(24.dp),
                )
                if (unreadNotificationCount > 0) {
                    Box(
                        modifier =
                            Modifier
                                .align(Alignment.BottomEnd)
                                .offset(x = 1.dp, y = 1.dp)
                                .size(6.dp)
                                .background(Tokens.colorBadgeUnread, CircleShape),
                    )
                }
            }

            Box(
                modifier =
                    Modifier
                        .size(Tokens.spacingLg)
                        .semantics { contentDescription = "설정" }
                        .clickable(role = Role.Button, onClick = onMenuTap),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    painter = painterResource(id = R.drawable.ic_settings),
                    contentDescription = null,
                    tint = Tokens.colorIconDisabled,
                    modifier = Modifier.size(22.dp),
                )
            }
        }
    }
}
