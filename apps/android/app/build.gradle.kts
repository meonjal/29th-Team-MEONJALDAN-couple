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
        applicationId = "app.meonjal.couple"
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
        // 로그인 전 임시 사용자 식별자(ADR 0008). 개발 시드의 사용자다. 비우면 오늘의 질문 카드를 숨긴다.
        buildConfigField("String", "DEV_USER_ID", "\"6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f\"")
    }

    buildTypes {
        release {
            // 운영 DB에는 시드 사용자가 없다(ADR 0008).
            buildConfigField("String", "DEV_USER_ID", "\"\"")
        }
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
