# Keep Apache HTTP classes
-keep class org.apache.http.** { *; }
-dontwarn org.apache.http.**

# Keep HTTP client classes
-keep class org.apache.http.client.** { *; }
-dontwarn org.apache.http.client.**

# Keep HTTP entity classes
-keep class org.apache.http.entity.** { *; }
-dontwarn org.apache.http.entity.**

# Keep HTTP message classes
-keep class org.apache.http.message.** { *; }
-dontwarn org.apache.http.message.**

# General HTTP library rules
-dontwarn org.apache.commons.logging.**
-dontwarn org.apache.http.conn.scheme.**
-dontwarn org.apache.http.annotation.**

# Flutter specific rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Image picker and camera related
-keep class androidx.** { *; }
-dontwarn androidx.**

# Google Play Core library
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# Error prone annotations
-keep class com.google.errorprone.** { *; }
-dontwarn com.google.errorprone.**

# JSR 305 annotations
-keep class javax.annotation.** { *; }
-dontwarn javax.annotation.**

# Crypto Tink
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**
