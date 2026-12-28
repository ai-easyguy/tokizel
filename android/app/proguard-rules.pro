# Widget providers are referenced from the manifest and by name from Dart
# (home_widget qualifiedAndroidName).
-keep class com.aiusagemonitor.ai_usage_monitor.** { *; }
-keep class es.antonborri.home_widget.** { *; }

# flutter_local_notifications uses Gson with generic type info.
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*

# Play Core classes referenced by the Flutter embedding (deferred components)
-dontwarn com.google.android.play.core.**
