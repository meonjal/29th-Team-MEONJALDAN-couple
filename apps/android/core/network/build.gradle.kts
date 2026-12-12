// OpenAPI 생성 클라이언트를 담는 순수 Kotlin(JVM) 모듈.
// src/main/kotlin/.../generated는 `pnpm api:generate`로만 바꾼다.
plugins {
    alias(libs.plugins.kotlin.jvm)
    alias(libs.plugins.kotlin.serialization)
}

java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}

kotlin {
    compilerOptions { jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17) }
}

dependencies {
    api(libs.retrofit)
    api(libs.coroutines.core)
    implementation(libs.retrofit.kotlinx.serialization)
    implementation(libs.retrofit.scalars)
    implementation(libs.serialization.json)
    implementation(libs.okhttp.logging)
}
