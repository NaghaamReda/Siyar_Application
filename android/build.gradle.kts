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
    val configureNamespace: (Project) -> Unit = { p ->
        if (p.plugins.hasPlugin("com.android.library") || p.plugins.hasPlugin("com.android.application")) {
            val androidExt = p.extensions.findByName("android")
            if (androidExt != null) {
                val getNamespace = androidExt.javaClass.methods.firstOrNull { it.name == "getNamespace" }
                val setNamespace = androidExt.javaClass.methods.firstOrNull { it.name == "setNamespace" && it.parameterCount == 1 }
                val currentNamespace = getNamespace?.invoke(androidExt)
                if (currentNamespace == null && setNamespace != null) {
                    val fallbackNamespace = if (p.name == "isar_flutter_libs") "dev.isar.isar_flutter_libs" else "com.plugin.${p.name.replace('-', '_')}"
                    setNamespace.invoke(androidExt, fallbackNamespace)
                }

                if (p.name == "isar_flutter_libs") {
                    val setCompileSdkVersion = androidExt.javaClass.methods.firstOrNull { 
                        (it.name == "setCompileSdkVersion" || it.name == "setCompileSdk") && 
                        (it.parameterTypes.firstOrNull() == Integer.TYPE || it.parameterTypes.firstOrNull() == java.lang.Integer::class.java) 
                    }
                    setCompileSdkVersion?.invoke(androidExt, 34)
                }
            }
        }
    }
    if (state.executed) {
        configureNamespace(this)
    } else {
        afterEvaluate { configureNamespace(this) }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
