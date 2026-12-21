package com.meonjaldan.couple

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import com.meonjaldan.couple.core.designsystem.CoupleTheme
import com.meonjaldan.couple.core.network.ApiServices
import com.meonjaldan.couple.feature.home.HomeRoute
import com.meonjaldan.couple.feature.home.HomeViewModel
import com.meonjaldan.couple.feature.home.LiveHomeFetcher

class MainActivity : ComponentActivity() {
    private val apiServices by lazy { ApiServices(BuildConfig.API_BASE_URL) }
    private val analyticsTracker by lazy {
        MixpanelAnalyticsTracker(applicationContext, BuildConfig.MIXPANEL_TOKEN)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val viewModel =
            HomeViewModel(
                fetcher = LiveHomeFetcher(apiServices.home),
                analytics = analyticsTracker,
            )
        setContent {
            CoupleTheme {
                HomeRoute(viewModel)
            }
        }
    }
}
