package com.meonjaldan.couple.feature.home

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.meonjaldan.couple.core.network.generated.apis.HealthApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

/** 서버 상태 확인. 테스트에서 가짜 구현으로 바꿀 수 있게 인터페이스로 둔다. */
fun interface HealthChecker {
    suspend fun status(): String
}

class LiveHealthChecker(
    private val api: HealthApi,
) : HealthChecker {
    override suspend fun status(): String {
        val response = api.getHealth()
        return response.body()?.status ?: error("Health check failed: ${response.code()}")
    }
}

sealed interface HomeUiState {
    data object Loading : HomeUiState

    data class Loaded(
        val status: String,
    ) : HomeUiState

    data object Failed : HomeUiState
}

class HomeViewModel(
    private val healthChecker: HealthChecker,
) : ViewModel() {
    private val _state = MutableStateFlow<HomeUiState>(HomeUiState.Loading)
    val state: StateFlow<HomeUiState> = _state.asStateFlow()

    fun load() {
        viewModelScope.launch {
            _state.value = HomeUiState.Loading
            _state.value =
                runCatching { healthChecker.status() }
                    .fold(onSuccess = { HomeUiState.Loaded(it) }, onFailure = { HomeUiState.Failed })
        }
    }
}
