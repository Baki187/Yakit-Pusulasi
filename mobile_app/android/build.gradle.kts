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
}
// Eklenti (plugin) kütüphaneleri en az 37 ile derlenmeli (receive_sharing_intent 1.9.0
// ve androidx bağımlılıkları). Eklentinin kendi build.gradle'ı compileSdk'yı
// (örn. geocoding_android: 33) sonradan yazdığı için değer afterEvaluate ile
// kütüphane betiği bittikten sonra verilir. Bu kayıt evaluationDependsOn'dan ÖNCE
// yapılır; böylece "project is already evaluated" hatası oluşmaz.
subprojects {
    afterEvaluate {
        if (plugins.hasPlugin("com.android.library")) {
            extensions.configure<com.android.build.api.dsl.LibraryExtension> {
                compileSdk = 37
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
