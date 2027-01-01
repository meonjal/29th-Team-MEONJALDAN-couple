package com.meonjaldan.couple

import android.content.Context
import android.graphics.Color
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import com.meonjaldan.couple.core.designsystem.CoupleTheme
import com.meonjaldan.couple.feature.home.AnalyticsTracker
import com.meonjaldan.couple.feature.home.EmotionRepository
import com.meonjaldan.couple.feature.home.HomeRoute
import com.meonjaldan.couple.feature.home.HomeViewModel
import com.meonjaldan.couple.feature.home.PreviewEmotionRepository
import com.meonjaldan.couple.feature.home.PreviewHomeFetcher
import com.meonjaldan.couple.feature.home.PreviewTodayQuestionFetcher
import com.meonjaldan.couple.feature.home.TodayQuestionFetcher

private object AppContainer {
    @Volatile
    private var tracker: AnalyticsTracker? = null

    fun analyticsTracker(appContext: Context): AnalyticsTracker =
        tracker ?: synchronized(this) {
            tracker ?: MixpanelAnalyticsTracker(appContext.applicationContext, BuildConfig.MIXPANEL_TOKEN)
                .also { tracker = it }
        }

    /** UT 시나리오가 로컬 백엔드 없이도 항상 동작하도록 로컬 프리뷰 어댑터를 사용한다. */
    fun todayQuestionFetcher(): TodayQuestionFetcher = PreviewTodayQuestionFetcher()

    fun emotionRepository(): EmotionRepository = PreviewEmotionRepository()
}

class MainActivity : ComponentActivity() {
    private val homeViewModel: HomeViewModel by viewModels {
        object : ViewModelProvider.Factory {
            @Suppress("UNCHECKED_CAST")
            override fun <T : ViewModel> create(modelClass: Class<T>): T =
                HomeViewModel(
                    fetcher = PreviewHomeFetcher(),
                    questionFetcher = AppContainer.todayQuestionFetcher(),
                    emotionRepository = AppContainer.emotionRepository(),
                    analytics = AppContainer.analyticsTracker(applicationContext),
                ) as T
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // 스플래시 테마는 첫 화면이 그려질 때까지만 쓴다. 로고 배경이 남지 않게 일반 테마로 바꾼다.
        setTheme(R.style.Theme_Couple)
        super.onCreate(savedInstanceState)
        // 앱은 밝은 화면만 있으므로 다크 모드에서도 시스템 바를 투명하게, 아이콘은 어둡게 둔다.
        val systemBarStyle = SystemBarStyle.light(scrim = Color.TRANSPARENT, darkScrim = Color.TRANSPARENT)
        enableEdgeToEdge(statusBarStyle = systemBarStyle, navigationBarStyle = systemBarStyle)
        setContent {
            CoupleTheme {
                HomeRoute(homeViewModel)
            }
        }
    }
}
