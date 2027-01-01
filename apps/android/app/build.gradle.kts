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
        versionCode =
            (
                (project.findProperty("VERSION_CODE") as? String)
                    ?: System.getenv("VERSION_CODE")
            )?.toIntOrNull() ?: 1
        versionName =
            (
                (project.findProperty("VERSION_NAME") as? String)
                    ?: System.getenv("VERSION_NAME")
            )?.takeIf { it.isNotBlank() } ?: "0.1.0"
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

    signingConfigs {
        val keystorePath = System.getenv("ANDROID_KEYSTORE_PATH")
        if (!keystorePath.isNullOrBlank()) {
            create("release") {
                storeFile = file(keystorePath)
                storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // 운영 DB에는 시드 사용자가 없다(ADR 0008).
            buildConfigField("String", "API_BASE_URL", "\"https://couple-user-api.meonjaldan.workers.dev/\"")
            buildConfigField("String", "DEV_USER_ID", "\"\"")
            signingConfigs.findByName("release")?.let { signingConfig = it }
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
