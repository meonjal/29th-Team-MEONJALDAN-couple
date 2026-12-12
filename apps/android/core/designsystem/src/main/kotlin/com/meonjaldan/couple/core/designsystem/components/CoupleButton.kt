package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import com.meonjaldan.couple.core.designsystem.generated.Tokens

enum class CoupleButtonVariant { Primary, Secondary }

/** 명세: packages/design-tokens/components/Button.md */
@Composable
fun CoupleButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    variant: CoupleButtonVariant = CoupleButtonVariant.Primary,
) {
    val isPrimary = variant == CoupleButtonVariant.Primary
    Box(
        modifier =
            modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(Tokens.radiusMd))
                .background(if (isPrimary) Tokens.colorBrandDefault else Tokens.colorBrandSubtle)
                .clickable(role = Role.Button, onClick = onClick)
                .padding(vertical = Tokens.spacingMd),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = text,
            fontSize = Tokens.fontSizeBody,
            fontWeight = FontWeight.SemiBold,
            color = if (isPrimary) Tokens.colorGray0 else Tokens.colorBrandDefault,
        )
    }
}
