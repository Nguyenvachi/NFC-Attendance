allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    // --- CHỈNH SỬA TẠI ĐÂY: Vô hiệu hóa đoạn ép phiên bản này ---
    // Lý do: Để Gradle tự động chọn phiên bản Kotlin phù hợp cho từng thư viện (nfc_manager, wakelock...)
    // configurations.all {
    //     resolutionStrategy {
    //         eachDependency {
    //             if (requested.group == "org.jetbrains.kotlin" && requested.name.startsWith("kotlin-stdlib")) {
    //                 useVersion("2.1.0")
    //             }
    //         }
    //     }
    // }
    // -----------------------------------------------------------

    afterEvaluate {
        // --- ĐOẠN CODE FIX LỖI INCONSISTENT JVM TARGET (GIỮ NGUYÊN - RẤT TỐT) ---

        // 1. Ép trình biên dịch Java (Javac) phải dùng bản 17 (Fix lỗi 1.8 vs 17)
        tasks.withType<JavaCompile> {
            sourceCompatibility = "17"
            targetCompatibility = "17"
        }

        // 2. Ép trình biên dịch Kotlin phải dùng bản 17
        if (project.plugins.hasPlugin("kotlin-android")) {
            tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile> {
                compilerOptions {
                    jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
                }
            }
        }

        // 3. Ép cấu hình Android Extension (cho chắc chắn)
        project.extensions.findByType(com.android.build.gradle.BaseExtension::class.java)?.apply {
            compileOptions {
                sourceCompatibility = JavaVersion.VERSION_17
                targetCompatibility = JavaVersion.VERSION_17
            }
        }
        // --------------------------------------------------
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}