# Keep Play Core In-App Updates, Shizuku & Flutter classes intact during R8 shrinking
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**
-keep class rikka.shizuku.** { *; }
-dontwarn rikka.shizuku.**
-keep class com.techkadak.kadakstore.** { *; }
