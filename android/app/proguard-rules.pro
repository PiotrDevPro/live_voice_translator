# ML Kit — keep all model classes (reflection/proxies)
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# whisper_ggml / whisper.cpp native bindings
-keep class **whisper** { *; }
-keep class com.whisper.** { *; }
-dontwarn com.whisper.**

# Keep generic signatures and serialization
-keepattributes Signature
-keepattributes *Annotation*

# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.**
-dontwarn io.flutter.plugins.**