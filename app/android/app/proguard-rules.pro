# Keep Play Core In-App Updates, Shizuku, Sherpa-ONNX & Flutter classes intact during R8 shrinking
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**
-keep class rikka.shizuku.** { *; }
-dontwarn rikka.shizuku.**
-keep class com.k2fsa.sherpa.onnx.** { *; }
-dontwarn com.k2fsa.sherpa.onnx.**
-keep class com.techkadak.kadakstore.** { *; }
