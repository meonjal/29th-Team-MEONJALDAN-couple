package com.meonjaldan.couple

import android.content.Context
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.viewModels
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import com.meonjaldan.couple.core.designsystem.CoupleTheme
import com.meonjaldan.couple.core.network.ApiServices
import com.meonjaldan.couple.feature.home.AnalyticsTracker
import com.meonjaldan.couple.feature.home.HomeRoute
import com.meonjaldan.couple.feature.home.HomeViewModel
import com.meonjaldan.couple.feature.home.LiveHomeFetcher

private object AppContainer {
    val apiServices: ApiServices by lazy { ApiServices(BuildConfig.API_BASE_URL) }

    @Volatile
    private var tracker: AnalyticsTracker? = null

    fun analyticsTracker(appContext: Context): AnalyticsTracker =
        tracker ?: synchronized(this) {
            tracker ?: MixpanelAnalyticsTracker(appContext.applicationContext, BuildConfig.MIXPANEL_TOKEN)
                .also { tracker = it }
        }
}

class MainActivity : ComponentActivity() {
    private val homeViewModel: HomeViewModel by viewModels {
        object : ViewModelProvider.Factory {
            @Suppress("UNCHECKED_CAST")
            override fun <T : ViewModel> create(modelClass: Class<T>): T =
                HomeViewModel(
                    fetcher = LiveHomeFetcher(AppContainer.apiServices.home),
                    analytics = AppContainer.analyticsTracker(applicationContext),
                ) as T
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            CoupleTheme {
                HomeRoute(homeViewModel)
            }
        }
    }
}
