# Keep Play Core In-App Updates, Shizuku & Flutter classes intact during R8 shrinking
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**
-keep class rikka.shizuku.** { *; }
-dontwarn rikka.shizuku.**
# v3.8.0 size: poori app keep karne ki jagah sirf manifest entry
# classes (MainActivity, widget provider, receiver, download
# service). Baaki Kotlin bridges MainActivity se seedha bulaaye
# jaate hain, R8 unhe khud sambhalta hai. CODEX smoke test:
# download/install/update/admin login shrink ke baad.
-keep class com.techkadak.kadakstore.MainActivity { *; }
-keep class com.techkadak.kadakstore.KadakWidgetProvider { *; }
-keep class com.techkadak.kadakstore.StreakReminderReceiver { *; }
-keep class com.techkadak.kadakstore.KadakDownloadService { *; }
