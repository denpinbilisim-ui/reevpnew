# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.reev.points.** { *; }

# Platform channel / plugin reflection
-keepclassmembers class * {
    @io.flutter.plugin.common.** <methods>;
}
-dontwarn io.flutter.**
