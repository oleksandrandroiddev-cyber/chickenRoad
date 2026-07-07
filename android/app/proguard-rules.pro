-keep class com.cluckchick.rom.Fsh {
    native <methods>;
    *;
}

-keep class com.cluckchick.rom.Ntv {
    public static *;
}

-keep class **.AdvertisingIdClient {
    *;
}

-keep class **.AdvertisingIdClient$Info {
    *;
}

-keep class com.cluckchick.rom.Msg {
    *;
}

-keepattributes RuntimeVisibleAnnotations,RuntimeInvisibleAnnotations,Signature,InnerClasses,EnclosingMethod
