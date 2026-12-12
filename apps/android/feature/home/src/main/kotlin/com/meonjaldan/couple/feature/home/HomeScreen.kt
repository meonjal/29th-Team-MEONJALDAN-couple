package com.meonjaldan.couple.feature.home

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import com.meonjaldan.couple.core.designsystem.components.CoupleButton
import com.meonjaldan.couple.core.designsystem.generated.Tokens

@Composable
fun HomeRoute(viewModel: HomeViewModel) {
    val state by viewModel.state.collectAsState()
    LaunchedEffect(Unit) { viewModel.load() }
    HomeScreen(state = state, onRetry = viewModel::load)
}

@Composable
fun HomeScreen(
    state: HomeUiState,
    onRetry: () -> Unit,
) {
    Column(
        modifier = Modifier.fillMaxSize().padding(Tokens.spacingLg),
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingLg, Alignment.CenterVertically),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text("Couple", fontSize = Tokens.fontSizeTitle, fontWeight = FontWeight.Bold, color = Tokens.colorTextPrimary)
        Text(
            text =
                when (state) {
                    HomeUiState.Loading -> "서버 확인 중"
                    is HomeUiState.Loaded -> "서버 상태: ${state.status}"
                    HomeUiState.Failed -> "서버에 연결할 수 없습니다"
                },
            fontSize = Tokens.fontSizeBody,
            color = Tokens.colorTextSecondary,
        )
        CoupleButton(text = "다시 확인", onClick = onRetry)
    }
}
