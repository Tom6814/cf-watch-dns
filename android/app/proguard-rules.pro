# Flutter and plugin platform channels are kept explicitly for release shrinking.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-dontwarn io.flutter.embedding.**
