# ProGuard rules for example app
# Exclude Java AWT classes that don't exist on Android

# Exclude all java.awt classes
-dontwarn java.awt.**
-keep class java.awt.** { *; }

# Exclude jj2000 display classes that use AWT
-dontwarn jj2000.disp.**
-keep class jj2000.disp.** { *; }

# Keep core jj2000 functionality
-keep class jj2000.j2k.decoder.Decoder { *; }
-keep class jj2000.j2k.util.ParameterList { *; }
-keep class jj2000.j2k.image.** { *; }

# Keep Flutter and plugin classes
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.example.sotaid_pluging.** { *; }
-keep class com.sotaid.nfc_reader.** { *; }

# Keep Google Play Core classes
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# Keep ML Kit classes
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# Keep specific ML Kit text recognition classes
-keep class com.google.mlkit.vision.text.chinese.** { *; }
-keep class com.google.mlkit.vision.text.devanagari.** { *; }
-keep class com.google.mlkit.vision.text.japanese.** { *; }
-keep class com.google.mlkit.vision.text.korean.** { *; }

# Keep NFC reader plugin classes
-keep class com.sotaid.nfc_reader.** { *; }
-keep class org.jmrtd.** { *; }
-keep class net.sf.scuba.** { *; }
-keep class com.github.mhshams.** { *; }

# Keep NFC reader plugin methods
-keepclassmembers class com.sotaid.nfc_reader.NfcReaderPlugin {
    public *;
}
-keepclassmembers class com.sotaid.nfc_reader.NfcReaderActivity {
    public *;
}
-keepclassmembers class com.sotaid.nfc_reader.MRZReaderActivity {
    public *;
}

# Keep all NFC reader plugin classes and their dependencies
-keep class com.sotaid.nfc_reader.** { *; }
-keep class org.jmrtd.** { *; }
-keep class net.sf.scuba.** { *; }
-keep class com.github.mhshams.** { *; }
-keep class edu.ucar.** { *; }
-keep class org.bouncycastle.** { *; }

# Keep NFC reader plugin activities
-keep public class com.sotaid.nfc_reader.NfcReaderActivity
-keep public class com.sotaid.nfc_reader.MRZReaderActivity

# Keep NFC reader plugin methods
-keep public class com.sotaid.nfc_reader.NfcReaderPlugin {
    public <init>();
    public void onAttachedToEngine(io.flutter.embedding.engine.plugins.FlutterPluginBinding);
    public void onMethodCall(io.flutter.plugin.common.MethodCall, io.flutter.plugin.common.MethodChannel$Result);
}

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep Parcelable implementations
-keepclassmembers class * implements android.os.Parcelable {
    static ** CREATOR;
}

# Keep Serializable classes
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}

