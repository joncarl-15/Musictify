allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

subprojects {
    // Force Java 17 compatibility for all android subprojects
    // Force Java 17 compatibility for all android subprojects
    val configureAndroid = {
        val android = extensions.findByName("android")
        if (android != null) {
            try {
                // Force Java 17 compatibility for all android subprojects
                val compileOptions = android.javaClass.getMethod("getCompileOptions").invoke(android)
                compileOptions.javaClass.getMethod("setSourceCompatibility", JavaVersion::class.java).invoke(compileOptions, JavaVersion.VERSION_17)
                compileOptions.javaClass.getMethod("setTargetCompatibility", JavaVersion::class.java).invoke(compileOptions, JavaVersion.VERSION_17)
                println("Successfully configured Java 17 for project: ${project.name}")
            } catch (e: Exception) {
                println("Failed to configure Java 17 for project ${project.name}: ${e.message}")
            }
        }
    }

    pluginManager.withPlugin("com.android.application") { configureAndroid() }
    pluginManager.withPlugin("com.android.library") { configureAndroid() }

    // Force Kotlin JVM target to 17
    pluginManager.withPlugin("org.jetbrains.kotlin.android") {
        tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
             compilerOptions {
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
            }
        }
    }
}

subprojects {
    if (project.name == "on_audio_query_android") {
        afterEvaluate {
            val android = extensions.findByName("android")
            if (android != null) {
                try {
                    val setNamespace = android.javaClass.getMethod("setNamespace", String::class.java)
                    setNamespace.invoke(android, "com.lucasjosino.on_audio_query")
                } catch (e: Exception) {
                    println("Failed to set namespace for on_audio_query_android: ${e.message}")
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
