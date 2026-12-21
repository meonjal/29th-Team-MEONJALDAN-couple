plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.compose)
}

android {
    namespace = "com.meonjaldan.couple"
    compileSdk {
        version = release(37) { minorApiLevel = 2 }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.meonjaldan.couple"
        minSdk = 26
        targetSdk = 37
        versionCode = 1
        versionName = "0.1.0"
        // 에뮬레이터에서 호스트의 localhost는 10.0.2.2다.
        buildConfigField("String", "API_BASE_URL", "\"http://10.0.2.2:3000/\"")
        val mixpanelToken =
            (
                (project.findProperty("MIXPANEL_TOKEN") as? String)
                    ?: System.getenv("MIXPANEL_TOKEN")
                    ?: ""
            ).trim()
                .replace("\r", "")
                .replace("\n", "")
        val escapedMixpanelToken = mixpanelToken.replace("\\", "\\\\").replace("\"", "\\\"")
        buildConfigField("String", "MIXPANEL_TOKEN", "\"$escapedMixpanelToken\"")
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }
}

dependencies {
    implementation(project(":core:designsystem"))
    implementation(project(":core:network"))
    implementation(project(":feature:home"))
    implementation(platform(libs.compose.bom))
    implementation(libs.compose.ui)
    implementation(libs.compose.material3)
    implementation(libs.activity.compose)
    implementation(libs.mixpanel)
}
