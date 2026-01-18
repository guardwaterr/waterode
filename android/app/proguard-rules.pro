# ============================================
# WATER GUARD - ProGuard Rules
# ============================================
# These rules are applied during release builds
# to handle R8 code shrinking and optimization.
# ============================================

# ============================================
# FLUTTER SPECIFIC RULES
# ============================================
# Keep Flutter engine classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }

# ============================================
# GOOGLE PLAY CORE - DEFERRED COMPONENTS
# ============================================
# Flutter's Android build may reference Google Play Core
# classes for deferred components (dynamic feature modules).
# If your app is not using this feature and does not include
# the Play Core library, R8 will fail because it cannot find
# these classes.
#
# These rules tell R8 to ignore the missing classes, which is
# safe because deferred components functionality will not be
# used at runtime.
# ============================================

# Play Core base classes
-dontwarn com.google.android.play.core.**

# Deferred components / Dynamic delivery
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

# Play Core SplitCompat
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication

# Play Core SplitInstall
-dontwarn com.google.android.play.core.splitinstall.SplitInstallException
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManager
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManagerFactory
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest$Builder
-dontwarn com.google.android.play.core.splitinstall.SplitInstallSessionState
-dontwarn com.google.android.play.core.splitinstall.SplitInstallStateUpdatedListener

# Play Core Tasks
-dontwarn com.google.android.play.core.tasks.OnFailureListener
-dontwarn com.google.android.play.core.tasks.OnSuccessListener
-dontwarn com.google.android.play.core.tasks.Task

# ============================================
# ADDITIONAL PLAY CORE CLASSES
# ============================================
# Additional Play Core classes that may be referenced
-dontwarn com.google.android.play.core.review.**
-dontwarn com.google.android.play.core.appupdate.**
-dontwarn com.google.android.play.core.assetpacks.**
-dontwarn com.google.android.play.core.common.**
-dontwarn com.google.android.play.core.listener.**

# ============================================
# KEEP ANNOTATIONS
# ============================================
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keepattributes Signature
-keepattributes Exceptions

# ============================================
# FLAME ENGINE (Game Engine)
# ============================================
# Keep Flame-related classes if they use reflection
-keep class org.libsdl.** { *; }

# ============================================
# SHARED PREFERENCES
# ============================================
-keep class androidx.datastore.** { *; }

# ============================================
# HIVE DATABASE
# ============================================
-keep class io.hive.** { *; }
-keep class hive.** { *; }

# ============================================
# NATIVE METHODS
# ============================================
-keepclasseswithmembernames class * {
    native <methods>;
}

# ============================================
# ENUMS
# ============================================
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# ============================================
# PARCELABLES
# ============================================
-keepclassmembers class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator CREATOR;
}

# ============================================
# SERIALIZATION
# ============================================
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}

# ============================================
# R8 FULL MODE COMPATIBILITY
# ============================================
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# ============================================
# PREVENT STRIPPING OF IMPORTANT CLASSES
# ============================================
-keep public class * extends android.app.Activity
-keep public class * extends android.app.Application
-keep public class * extends android.app.Service
-keep public class * extends android.content.BroadcastReceiver
-keep public class * extends android.content.ContentProvider
