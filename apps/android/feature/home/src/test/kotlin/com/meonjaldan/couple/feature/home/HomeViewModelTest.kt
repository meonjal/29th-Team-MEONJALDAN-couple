package com.meonjaldan.couple.feature.home

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class HomeViewModelTest {
    @Before
    fun setUp() = Dispatchers.setMain(UnconfinedTestDispatcher())

    @After
    fun tearDown() = Dispatchers.resetMain()

    @Test
    fun `서버 상태를 불러오면 Loaded가 된다`() {
        val viewModel = HomeViewModel { "ok" }

        viewModel.load()

        assertEquals(HomeUiState.Loaded("ok"), viewModel.state.value)
    }

    @Test
    fun `요청이 실패하면 Failed가 된다`() {
        val viewModel = HomeViewModel { error("down") }

        viewModel.load()

        assertEquals(HomeUiState.Failed, viewModel.state.value)
    }
}
