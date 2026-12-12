package com.meonjaldan.couple.core.designsystem

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import com.meonjaldan.couple.core.designsystem.generated.Tokens

@Composable
fun CoupleTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme =
            lightColorScheme(
                primary = Tokens.colorBrandDefault,
                background = Tokens.colorBackgroundDefault,
                surface = Tokens.colorBackgroundDefault,
                onBackground = Tokens.colorTextPrimary,
                onSurface = Tokens.colorTextPrimary,
            ),
        content = content,
    )
}
