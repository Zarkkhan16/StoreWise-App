# Keep MLKit text recognition classes
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.mlkit.vision.text.chinese.** { *; }
-keep class com.google.mlkit.vision.text.devanagari.** { *; }
-keep class com.google.mlkit.vision.text.japanese.** { *; }
-keep class com.google.mlkit.vision.text.korean.** { *; }

# Keep all native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep all classes in the app package
-keep class com.myses.storewiseapp.** { *; }

# Google HTTP Client - ignore missing optional dependencies
-dontwarn javax.naming.**
-dontwarn org.ietf.jgss.**
-dontwarn org.apache.http.conn.ssl.DefaultHostnameVerifier
-dontwarn org.apache.http.impl.auth.GGSSchemeBase
-dontwarn org.apache.http.auth.KerberosCredentials

# Keep Google API Client classes
-keep class com.google.api.client.** { *; }
-keep class com.google.http.client.** { *; }
-keep class com.google.apis.** { *; } 

# Google Drive API (package is com.google.api.services.drive.*)
-keep class com.google.api.services.drive.** { *; }

# Required for Google API Client reflection/generics + @Key fields
-keepattributes Signature,Exceptions,InnerClasses,EnclosingMethod,*Annotation*

# Keep fields annotated with @Key (used heavily by Google API Client models)
-keepclassmembers class * {
    @com.google.api.client.util.Key <fields>;
}

# Keep common base types used for JSON mapping
-keep class * extends com.google.api.client.json.GenericJson { *; }
-keep class * extends com.google.api.client.util.GenericData { *; }

# Gson is used via GsonFactory; keep it safe under R8
-keep class com.google.gson.** { *; }