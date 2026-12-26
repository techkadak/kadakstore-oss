plugins {
    id("com.android.application") version "9.3.1" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.4.21" apply false
}
gradle.buildFinished {
    val f = failure
    if (f != null) {
        var e: Throwable? = f
        while (e != null) {
            println("::error::BUILDERR " + (e.message ?: e.toString()).replace("\n", " | ").take(900))
            e = e.cause
        }
    }
}
