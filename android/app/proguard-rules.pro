-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Pertahankan ComponentRegistrar & constructor-nya agar MlKitContext dapat
# menginisialisasi SharedPrefManager dan komponen ML Kit pada build release (R8).
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
    java.util.List getComponents();
}
-keep class * implements com.google.android.datatransport.runtime.backends.BackendFactory {
    <init>();
}
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class com.google.android.libraries.vision.** { *; }

# flutter_local_notifications: tanpa aturan ini R8 (build release) merusak
# penyimpanan notifikasi terjadwal sehingga pengingat tidak muncul.
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class * extends com.google.gson.reflect.TypeToken
-keep class com.google.gson.** { *; }
