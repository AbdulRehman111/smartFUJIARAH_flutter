import com.android.build.api.dsl.LibraryExtension
import org.gradle.api.file.Directory
import org.gradle.api.tasks.Delete

allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://jitpack.io") }
    }
}


val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()

rootProject.layout.buildDirectory.value(newBuildDir)

// Configure all subproject build directories first.
subprojects {
    val newSubprojectBuildDir: Directory =
        newBuildDir.dir(project.name)

    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// Evaluate the app only after build-directory configuration.
subprojects {
    project.evaluationDependsOn(":app")
}

/*
 * Force ObjectBox library to compile against SDK 37.
 *
 * objectbox_flutter_libs 4.3.1 declares compileSdk 31,
 * but its resolved AndroidX dependencies require 34+.
 */
subprojects {
    if (name == "objectbox_flutter_libs") {
        pluginManager.withPlugin("com.android.library") {
            extensions.configure<LibraryExtension> {
                compileSdk = 37
            }
        }

        afterEvaluate {
            extensions.configure<LibraryExtension> {
                compileSdk = 37
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}


