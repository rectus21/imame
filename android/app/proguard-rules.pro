# Preserve Flutter wrapper & home screen widget entry points under R8
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

-keep class com.rectus.tesbih_3d.ImameWidgetProvider { *; }
-keep class com.rectus.tesbih_3d.MainActivity { *; }

-dontwarn kotlin.**
-dontwarn kotlinx.coroutines.**
-dontwarn com.google.android.play.core.**
