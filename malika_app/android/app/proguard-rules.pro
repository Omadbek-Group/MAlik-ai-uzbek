# Internetsiz AI va ovoz kutubxonalari JNI orqali chaqiriladi — R8 ularni o'chirmasin.
-keep class com.k2fsa.sherpa.onnx.** { *; }
-keep class com.google.ai.edge.** { *; }
-keep class com.google.mediapipe.** { *; }
-dontwarn com.google.ai.edge.**
-dontwarn com.google.mediapipe.**
