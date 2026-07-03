# ─── Flutter engine & plugins ───
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.plugins.webviewflutter.** { *; }

# ─── Attribution SDK ───
-keep class com.appsflyer.** { *; }
-dontwarn com.appsflyer.**

# ─── Messaging / App Check ───
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# ─── Deferred components (Play Core) ───
-dontwarn com.google.android.play.core.**

# ─── JNI bridge methods ───
-keepclasseswithmembernames class * {
    native <methods>;
}

# ─── Parcelable creators ───
-keep class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator *;
}

# ─── Strip verbose logging from release ───
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
