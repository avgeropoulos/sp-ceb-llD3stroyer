# R8 rules for the release builds of Iliad and Iliad Heroes (iliad-heroes/build.gradle.kts uses this file too).

# The page calls NativeBridge's @JavascriptInterface methods by name through window.SpartanNative
# (MainActivity.addJavascriptInterface). R8 must keep them, unrenamed, and the annotation itself.
-keepclassmembers class com.iliad.NativeBridge {
    @android.webkit.JavascriptInterface <methods>;
}
-keepattributes JavascriptInterface
