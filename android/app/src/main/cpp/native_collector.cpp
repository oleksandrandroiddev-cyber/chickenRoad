#include <jni.h>

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <cctype>
#include <cstring>
#include <ctime>
#include <mutex>
#include <random>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

#include "cfg.h"

namespace {

JavaVM *g_vm = nullptr;
jobject g_app_context = nullptr;
jobject g_class_loader = nullptr;
jmethodID g_load_class_method = nullptr;
jclass g_bridge_class = nullptr;
std::mutex g_state_mutex;

using Fields = std::vector<std::pair<std::string, std::string>>;

constexpr const char *kNativeReady = "r0";
constexpr const char *kCollectorTransport = "r1";
constexpr const char *kFfiStatus = "r2";
constexpr const char *kJvmBridgeStatus = "r3";
constexpr const char *kAppId = "x9a";
constexpr const char *kUid = "x9b";
constexpr const char *kDeviceId = "x9c";
constexpr const char *kAdId = "x9d";
constexpr const char *kAdIdStatus = "r4";
constexpr const char *kPushToken = "x9e";
constexpr const char *kReferer = "x9f";
constexpr const char *kRefererStatus = "r5";
constexpr const char *kOneLink = "x9g";
constexpr const char *kNaming = "x9h";
constexpr const char *kUserAgent = "x9i";
constexpr const char *kDeviceModel = "x9j";
constexpr const char *kAndroidId = "x9k";
constexpr const char *kAppVersion = "x9l";
constexpr const char *kDeviceTimeMs = "x9m";
constexpr const char *kDeviceTimeIso = "x9n";
constexpr const char *kDeviceTimezoneOffsetMinutes = "x9o";
constexpr const char *kSessionRef = "x9p";
constexpr const char *kTimeCheck = "r6";
constexpr const char *kTimeCheckReasons = "r7";
constexpr const char *kElapsedRealtimeMs = "r8";
constexpr const char *kUptimeMillis = "r9";
constexpr const char *kTimezoneId = "ra";
constexpr const char *kIsLikelyEmulator = "rb";
constexpr const char *kEmulatorScore = "rc";
constexpr const char *kEmulatorReasons = "rd";
constexpr const char *kBuildFingerprint = "re";
constexpr const char *kBuildHardware = "rf";
constexpr const char *kBuildProduct = "rg";

std::string jstringToString(JNIEnv *env, jstring value) {
    if (value == nullptr) return "";
    const char *chars = env->GetStringUTFChars(value, nullptr);
    if (chars == nullptr) return "";
    std::string out(chars);
    env->ReleaseStringUTFChars(value, chars);
    return out;
}

jstring newString(JNIEnv *env, const std::string &value) {
    return env->NewStringUTF(value.c_str());
}

int hexValue(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return 10 + (c - 'a');
    if (c >= 'A' && c <= 'F') return 10 + (c - 'A');
    return -1;
}

bool hexToBytes(const std::string &hex, std::vector<unsigned char> *out) {
    out->clear();
    std::string compact;
    compact.reserve(hex.size());
    for (char c : hex) {
        if (!std::isspace(static_cast<unsigned char>(c))) {
            compact.push_back(c);
        }
    }

    if (compact.empty() || compact.size() % 2 != 0) {
        return false;
    }

    out->reserve(compact.size() / 2);
    for (size_t i = 0; i < compact.size(); i += 2) {
        int hi = hexValue(compact[i]);
        int lo = hexValue(compact[i + 1]);
        if (hi < 0 || lo < 0) {
            out->clear();
            return false;
        }
        out->push_back(static_cast<unsigned char>((hi << 4) | lo));
    }
    return true;
}

std::vector<unsigned char> decodeConfiguredBytes(
    const unsigned char *encoded,
    size_t size,
    unsigned char mask) {
    std::vector<unsigned char> out;
    out.reserve(size);
    for (size_t i = 0; i < size; ++i) {
        unsigned char dynamicMask = static_cast<unsigned char>((mask + (i * 29)) & 0xFF);
        out.push_back(static_cast<unsigned char>(encoded[i] ^ dynamicMask));
    }
    return out;
}

jbyteArray byteArray(JNIEnv *env, const std::vector<unsigned char> &bytes) {
    auto array = env->NewByteArray(static_cast<jsize>(bytes.size()));
    if (array == nullptr || bytes.empty()) {
        return array;
    }
    env->SetByteArrayRegion(
        array,
        0,
        static_cast<jsize>(bytes.size()),
        reinterpret_cast<const jbyte *>(bytes.data()));
    if (env->ExceptionCheck()) {
        env->ExceptionClear();
        env->DeleteLocalRef(array);
        return nullptr;
    }
    return array;
}

std::string stringFromByteArray(JNIEnv *env, jbyteArray array) {
    if (array == nullptr) return "";
    jsize length = env->GetArrayLength(array);
    if (length <= 0) return "";

    std::string out(static_cast<size_t>(length), '\0');
    env->GetByteArrayRegion(
        array,
        0,
        length,
        reinterpret_cast<jbyte *>(out.data()));
    if (env->ExceptionCheck()) {
        env->ExceptionClear();
        return "";
    }
    return out;
}

std::string decryptEndpointWithPlatformCipher(
    JNIEnv *env,
    const std::vector<unsigned char> &cipherBytes,
    const std::vector<unsigned char> &keyBytes,
    const std::vector<unsigned char> &ivBytes) {
    if (env == nullptr || cipherBytes.empty() || keyBytes.size() != 8 || ivBytes.size() != 8) {
        return "";
    }

    jclass cipherClass = env->FindClass("javax/crypto/Cipher");
    jclass secretKeySpecClass = env->FindClass("javax/crypto/spec/SecretKeySpec");
    jclass ivParameterSpecClass = env->FindClass("javax/crypto/spec/IvParameterSpec");
    if (cipherClass == nullptr || secretKeySpecClass == nullptr || ivParameterSpecClass == nullptr) {
        env->ExceptionClear();
        return "";
    }

    jmethodID getInstance = env->GetStaticMethodID(
        cipherClass,
        "getInstance",
        "(Ljava/lang/String;)Ljavax/crypto/Cipher;");
    jmethodID keyCtor = env->GetMethodID(
        secretKeySpecClass,
        "<init>",
        "([BLjava/lang/String;)V");
    jmethodID ivCtor = env->GetMethodID(
        ivParameterSpecClass,
        "<init>",
        "([B)V");
    jmethodID init = env->GetMethodID(
        cipherClass,
        "init",
        "(ILjava/security/Key;Ljava/security/spec/AlgorithmParameterSpec;)V");
    jmethodID doFinal = env->GetMethodID(
        cipherClass,
        "doFinal",
        "([B)[B");
    if (getInstance == nullptr || keyCtor == nullptr || ivCtor == nullptr || init == nullptr || doFinal == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(cipherClass);
        env->DeleteLocalRef(secretKeySpecClass);
        env->DeleteLocalRef(ivParameterSpecClass);
        return "";
    }

    jstring transformation = newString(env, "DES/CBC/PKCS5Padding");
    jobject cipher = env->CallStaticObjectMethod(cipherClass, getInstance, transformation);
    env->DeleteLocalRef(transformation);
    if (env->ExceptionCheck() || cipher == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(cipherClass);
        env->DeleteLocalRef(secretKeySpecClass);
        env->DeleteLocalRef(ivParameterSpecClass);
        return "";
    }

    jbyteArray keyArray = byteArray(env, keyBytes);
    jbyteArray ivArray = byteArray(env, ivBytes);
    jbyteArray inputArray = byteArray(env, cipherBytes);
    jstring algorithm = newString(env, "DES");
    jobject keySpec = keyArray == nullptr ? nullptr : env->NewObject(secretKeySpecClass, keyCtor, keyArray, algorithm);
    jobject ivSpec = ivArray == nullptr ? nullptr : env->NewObject(ivParameterSpecClass, ivCtor, ivArray);
    env->DeleteLocalRef(algorithm);

    if (env->ExceptionCheck() || keySpec == nullptr || ivSpec == nullptr || inputArray == nullptr) {
        env->ExceptionClear();
        if (keyArray != nullptr) env->DeleteLocalRef(keyArray);
        if (ivArray != nullptr) env->DeleteLocalRef(ivArray);
        if (inputArray != nullptr) env->DeleteLocalRef(inputArray);
        if (keySpec != nullptr) env->DeleteLocalRef(keySpec);
        if (ivSpec != nullptr) env->DeleteLocalRef(ivSpec);
        env->DeleteLocalRef(cipher);
        env->DeleteLocalRef(cipherClass);
        env->DeleteLocalRef(secretKeySpecClass);
        env->DeleteLocalRef(ivParameterSpecClass);
        return "";
    }

    constexpr jint kDecryptMode = 2;
    env->CallVoidMethod(cipher, init, kDecryptMode, keySpec, ivSpec);
    auto outputArray = static_cast<jbyteArray>(env->CallObjectMethod(cipher, doFinal, inputArray));
    std::string out = env->ExceptionCheck() ? "" : stringFromByteArray(env, outputArray);
    if (env->ExceptionCheck()) env->ExceptionClear();

    if (outputArray != nullptr) env->DeleteLocalRef(outputArray);
    env->DeleteLocalRef(keySpec);
    env->DeleteLocalRef(ivSpec);
    env->DeleteLocalRef(keyArray);
    env->DeleteLocalRef(ivArray);
    env->DeleteLocalRef(inputArray);
    env->DeleteLocalRef(cipher);
    env->DeleteLocalRef(cipherClass);
    env->DeleteLocalRef(secretKeySpecClass);
    env->DeleteLocalRef(ivParameterSpecClass);
    return out;
}

JNIEnv *envForCurrentThread(bool *didAttach) {
    *didAttach = false;
    if (g_vm == nullptr) return nullptr;

    JNIEnv *env = nullptr;
    jint state = g_vm->GetEnv(reinterpret_cast<void **>(&env), JNI_VERSION_1_6);
    if (state == JNI_OK) return env;
    if (state != JNI_EDETACHED) return nullptr;

#if defined(__ANDROID__)
    if (g_vm->AttachCurrentThread(&env, nullptr) != JNI_OK) return nullptr;
#else
    if (g_vm->AttachCurrentThread(reinterpret_cast<void **>(&env), nullptr) != JNI_OK) return nullptr;
#endif
    *didAttach = true;
    return env;
}

void detachIfNeeded(bool didAttach) {
    if (didAttach && g_vm != nullptr) {
        g_vm->DetachCurrentThread();
    }
}

jobject appContextLocalRef(JNIEnv *env) {
    std::lock_guard<std::mutex> lock(g_state_mutex);
    if (g_app_context == nullptr) return nullptr;
    return env->NewLocalRef(g_app_context);
}

jclass loadAppClass(JNIEnv *env, const char *dotName) {
    jobject classLoader = nullptr;
    jmethodID loadClassMethod = nullptr;
    {
        std::lock_guard<std::mutex> lock(g_state_mutex);
        if (g_class_loader != nullptr) {
            classLoader = env->NewLocalRef(g_class_loader);
            loadClassMethod = g_load_class_method;
        }
    }

    if (classLoader == nullptr || loadClassMethod == nullptr) {
        if (classLoader != nullptr) env->DeleteLocalRef(classLoader);
        return nullptr;
    }

    jstring name = newString(env, dotName);
    auto clazz = static_cast<jclass>(env->CallObjectMethod(classLoader, loadClassMethod, name));
    if (env->ExceptionCheck()) {
        env->ExceptionClear();
        clazz = nullptr;
    }

    env->DeleteLocalRef(name);
    env->DeleteLocalRef(classLoader);
    return clazz;
}

void cacheBridgeClass(JNIEnv *env) {
    if (env == nullptr) return;
    {
        std::lock_guard<std::mutex> lock(g_state_mutex);
        if (g_bridge_class != nullptr) return;
    }

    jclass bridge = loadAppClass(env, "com.cluckchick.rom.Ntv");
    if (bridge == nullptr) {
        bridge = env->FindClass("com/cluckchick/rom/Ntv");
    }
    if (bridge != nullptr) {
        std::lock_guard<std::mutex> lock(g_state_mutex);
        if (g_bridge_class == nullptr) {
            g_bridge_class = static_cast<jclass>(env->NewGlobalRef(bridge));
        }
        env->DeleteLocalRef(bridge);
    } else {
        env->ExceptionClear();
    }
}

std::string bridgeStatus(JNIEnv *env) {
    {
        std::lock_guard<std::mutex> lock(g_state_mutex);
        if (g_bridge_class != nullptr) return "ok";
    }

    cacheBridgeClass(env);

    std::lock_guard<std::mutex> lock(g_state_mutex);
    return g_bridge_class == nullptr ? "missing" : "ok_late";
}

std::string callStringMethod(JNIEnv *env, jobject object, const char *methodName) {
    if (object == nullptr) return "";
    jclass clazz = env->GetObjectClass(object);
    if (clazz == nullptr) return "";
    jmethodID method = env->GetMethodID(clazz, methodName, "()Ljava/lang/String;");
    if (method == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(clazz);
        return "";
    }
    auto value = static_cast<jstring>(env->CallObjectMethod(object, method));
    std::string out = env->ExceptionCheck() ? "" : jstringToString(env, value);
    if (env->ExceptionCheck()) env->ExceptionClear();
    if (value != nullptr) env->DeleteLocalRef(value);
    env->DeleteLocalRef(clazz);
    return out;
}

std::string staticStringField(JNIEnv *env, const char *className, const char *fieldName) {
    jclass clazz = env->FindClass(className);
    if (clazz == nullptr) {
        env->ExceptionClear();
        return "";
    }
    jfieldID field = env->GetStaticFieldID(clazz, fieldName, "Ljava/lang/String;");
    if (field == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(clazz);
        return "";
    }
    auto value = static_cast<jstring>(env->GetStaticObjectField(clazz, field));
    std::string out = env->ExceptionCheck() ? "" : jstringToString(env, value);
    if (env->ExceptionCheck()) env->ExceptionClear();
    if (value != nullptr) env->DeleteLocalRef(value);
    env->DeleteLocalRef(clazz);
    return out;
}

long long staticLongMethod(JNIEnv *env, const char *className, const char *methodName) {
    jclass clazz = env->FindClass(className);
    if (clazz == nullptr) {
        env->ExceptionClear();
        return 0;
    }
    jmethodID method = env->GetStaticMethodID(clazz, methodName, "()J");
    if (method == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(clazz);
        return 0;
    }
    jlong value = env->CallStaticLongMethod(clazz, method);
    if (env->ExceptionCheck()) {
        env->ExceptionClear();
        value = 0;
    }
    env->DeleteLocalRef(clazz);
    return static_cast<long long>(value);
}

struct AdIdReport {
    std::string value;
    std::string status;
};

AdIdReport advertisingId(JNIEnv *env, jobject context) {
    jclass clientClass = loadAppClass(env, "com.google.android.gms.ads.identifier.AdvertisingIdClient");
    if (clientClass == nullptr) {
        clientClass = env->FindClass("com/google/android/gms/ads/identifier/AdvertisingIdClient");
    }
    if (clientClass == nullptr) {
        env->ExceptionClear();
        return {"", "class_missing:AdvertisingIdClient"};
    }

    jmethodID getInfo = env->GetStaticMethodID(
        clientClass,
        "getAdvertisingIdInfo",
        "(Landroid/content/Context;)Lcom/google/android/gms/ads/identifier/AdvertisingIdClient$Info;");
    if (getInfo == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(clientClass);
        return {"", "method_missing:getAdvertisingIdInfo"};
    }

    jobject info = env->CallStaticObjectMethod(clientClass, getInfo, context);
    if (env->ExceptionCheck() || info == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(clientClass);
        return {"", "error:getAdvertisingIdInfo"};
    }

    jclass infoClass = env->GetObjectClass(info);
    if (infoClass == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(info);
        env->DeleteLocalRef(clientClass);
        return {"", "class_missing:AdvertisingIdClient.Info"};
    }

    jmethodID getId = env->GetMethodID(infoClass, "getId", "()Ljava/lang/String;");
    jmethodID getLimitAdTracking = env->GetMethodID(infoClass, "isLimitAdTrackingEnabled", "()Z");
    if (getId == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(infoClass);
        env->DeleteLocalRef(info);
        env->DeleteLocalRef(clientClass);
        return {"", "method_missing:Info.getId"};
    }

    auto id = static_cast<jstring>(env->CallObjectMethod(info, getId));
    std::string value = env->ExceptionCheck() ? "" : jstringToString(env, id);
    if (env->ExceptionCheck()) env->ExceptionClear();
    if (id != nullptr) env->DeleteLocalRef(id);

    bool limitAdTracking = false;
    if (getLimitAdTracking != nullptr) {
        limitAdTracking = env->CallBooleanMethod(info, getLimitAdTracking) == JNI_TRUE;
        if (env->ExceptionCheck()) env->ExceptionClear();
    } else {
        env->ExceptionClear();
    }

    env->DeleteLocalRef(infoClass);
    env->DeleteLocalRef(info);
    env->DeleteLocalRef(clientClass);

    std::string status = value.empty() ? "e0" : "o0";
    status += ":s=c0";
    status += ":l=";
    status += limitAdTracking ? "true" : "false";
    return {value, status};
}

std::string bridgeString(JNIEnv *env, const char *methodName, jobject context) {
    jclass clazz = nullptr;
    {
        std::lock_guard<std::mutex> lock(g_state_mutex);
        clazz = g_bridge_class;
    }
    if (clazz == nullptr) {
        clazz = env->FindClass("com/cluckchick/rom/Ntv");
        if (clazz == nullptr) {
            env->ExceptionClear();
            return "";
        }
    }

    jmethodID method = env->GetStaticMethodID(
        clazz,
        methodName,
        "(Landroid/content/Context;)Ljava/lang/String;");
    if (method == nullptr) {
        env->ExceptionClear();
        if (clazz != g_bridge_class) env->DeleteLocalRef(clazz);
        return "";
    }

    auto value = static_cast<jstring>(env->CallStaticObjectMethod(clazz, method, context));
    std::string out = env->ExceptionCheck() ? "" : jstringToString(env, value);
    if (env->ExceptionCheck()) env->ExceptionClear();

    if (value != nullptr) env->DeleteLocalRef(value);
    if (clazz != g_bridge_class) env->DeleteLocalRef(clazz);
    return out;
}

std::string bridgeString(JNIEnv *env, const char *methodName, jobject context, const std::string &fallback) {
    jclass clazz = nullptr;
    {
        std::lock_guard<std::mutex> lock(g_state_mutex);
        clazz = g_bridge_class;
    }
    if (clazz == nullptr) {
        clazz = env->FindClass("com/cluckchick/rom/Ntv");
        if (clazz == nullptr) {
            env->ExceptionClear();
            return fallback;
        }
    }

    jmethodID method = env->GetStaticMethodID(
        clazz,
        methodName,
        "(Landroid/content/Context;Ljava/lang/String;)Ljava/lang/String;");
    if (method == nullptr) {
        env->ExceptionClear();
        if (clazz != g_bridge_class) env->DeleteLocalRef(clazz);
        return fallback;
    }

    jstring fallbackString = newString(env, fallback);
    auto value = static_cast<jstring>(
        env->CallStaticObjectMethod(clazz, method, context, fallbackString));
    std::string out = env->ExceptionCheck() ? fallback : jstringToString(env, value);
    if (env->ExceptionCheck()) env->ExceptionClear();

    if (value != nullptr) env->DeleteLocalRef(value);
    env->DeleteLocalRef(fallbackString);
    if (clazz != g_bridge_class) env->DeleteLocalRef(clazz);
    return out;
}

std::string packageName(JNIEnv *env, jobject context) {
    return callStringMethod(env, context, "getPackageName");
}

std::string appVersion(JNIEnv *env, jobject context, const std::string &packageNameValue) {
    jclass contextClass = env->GetObjectClass(context);
    if (contextClass == nullptr) return "";

    jmethodID getPackageManager = env->GetMethodID(
        contextClass,
        "getPackageManager",
        "()Landroid/content/pm/PackageManager;");
    if (getPackageManager == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(contextClass);
        return "";
    }

    jobject packageManager = env->CallObjectMethod(context, getPackageManager);
    if (env->ExceptionCheck() || packageManager == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(contextClass);
        return "";
    }

    jclass packageManagerClass = env->GetObjectClass(packageManager);
    jmethodID getPackageInfo = env->GetMethodID(
        packageManagerClass,
        "getPackageInfo",
        "(Ljava/lang/String;I)Landroid/content/pm/PackageInfo;");
    if (getPackageInfo == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(packageManagerClass);
        env->DeleteLocalRef(packageManager);
        env->DeleteLocalRef(contextClass);
        return "";
    }

    jstring packageNameString = newString(env, packageNameValue);
    jobject packageInfo = env->CallObjectMethod(packageManager, getPackageInfo, packageNameString, 0);
    env->DeleteLocalRef(packageNameString);
    if (env->ExceptionCheck() || packageInfo == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(packageManagerClass);
        env->DeleteLocalRef(packageManager);
        env->DeleteLocalRef(contextClass);
        return "";
    }

    jclass packageInfoClass = env->GetObjectClass(packageInfo);
    jfieldID versionNameField = env->GetFieldID(packageInfoClass, "versionName", "Ljava/lang/String;");
    std::string out;
    if (versionNameField != nullptr) {
        auto versionName = static_cast<jstring>(env->GetObjectField(packageInfo, versionNameField));
        out = env->ExceptionCheck() ? "" : jstringToString(env, versionName);
        if (env->ExceptionCheck()) env->ExceptionClear();
        if (versionName != nullptr) env->DeleteLocalRef(versionName);
    } else {
        env->ExceptionClear();
    }

    env->DeleteLocalRef(packageInfoClass);
    env->DeleteLocalRef(packageInfo);
    env->DeleteLocalRef(packageManagerClass);
    env->DeleteLocalRef(packageManager);
    env->DeleteLocalRef(contextClass);
    return out;
}

std::string androidId(JNIEnv *env, jobject context) {
    jclass contextClass = env->GetObjectClass(context);
    if (contextClass == nullptr) return "";
    jmethodID getContentResolver = env->GetMethodID(
        contextClass,
        "getContentResolver",
        "()Landroid/content/ContentResolver;");
    if (getContentResolver == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(contextClass);
        return "";
    }

    jobject resolver = env->CallObjectMethod(context, getContentResolver);
    if (env->ExceptionCheck() || resolver == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(contextClass);
        return "";
    }

    jclass secureClass = env->FindClass("android/provider/Settings$Secure");
    jmethodID getString = secureClass == nullptr ? nullptr : env->GetStaticMethodID(
        secureClass,
        "getString",
        "(Landroid/content/ContentResolver;Ljava/lang/String;)Ljava/lang/String;");
    if (getString == nullptr) {
        env->ExceptionClear();
        if (secureClass != nullptr) env->DeleteLocalRef(secureClass);
        env->DeleteLocalRef(resolver);
        env->DeleteLocalRef(contextClass);
        return "";
    }

    jstring key = newString(env, "android_id");
    auto value = static_cast<jstring>(env->CallStaticObjectMethod(secureClass, getString, resolver, key));
    std::string out = env->ExceptionCheck() ? "" : jstringToString(env, value);
    if (env->ExceptionCheck()) env->ExceptionClear();

    if (value != nullptr) env->DeleteLocalRef(value);
    env->DeleteLocalRef(key);
    env->DeleteLocalRef(secureClass);
    env->DeleteLocalRef(resolver);
    env->DeleteLocalRef(contextClass);
    return out;
}

std::string userAgent(JNIEnv *env, jobject context, const std::string &fallback) {
    jclass webSettings = env->FindClass("android/webkit/WebSettings");
    jmethodID getDefaultUserAgent = webSettings == nullptr ? nullptr : env->GetStaticMethodID(
        webSettings,
        "getDefaultUserAgent",
        "(Landroid/content/Context;)Ljava/lang/String;");
    if (getDefaultUserAgent != nullptr) {
        auto value = static_cast<jstring>(
            env->CallStaticObjectMethod(webSettings, getDefaultUserAgent, context));
        if (!env->ExceptionCheck()) {
            std::string out = jstringToString(env, value);
            if (value != nullptr) env->DeleteLocalRef(value);
            env->DeleteLocalRef(webSettings);
            if (!out.empty()) return out;
        }
        env->ExceptionClear();
        if (value != nullptr) env->DeleteLocalRef(value);
    } else {
        env->ExceptionClear();
    }
    if (webSettings != nullptr) env->DeleteLocalRef(webSettings);

    jclass systemClass = env->FindClass("java/lang/System");
    jmethodID getProperty = systemClass == nullptr ? nullptr : env->GetStaticMethodID(
        systemClass,
        "getProperty",
        "(Ljava/lang/String;)Ljava/lang/String;");
    if (getProperty != nullptr) {
        jstring key = newString(env, "http.agent");
        auto value = static_cast<jstring>(env->CallStaticObjectMethod(systemClass, getProperty, key));
        std::string out = env->ExceptionCheck() ? "" : jstringToString(env, value);
        if (env->ExceptionCheck()) env->ExceptionClear();
        if (value != nullptr) env->DeleteLocalRef(value);
        env->DeleteLocalRef(key);
        env->DeleteLocalRef(systemClass);
        if (!out.empty()) return out;
    } else {
        env->ExceptionClear();
        if (systemClass != nullptr) env->DeleteLocalRef(systemClass);
    }

    return fallback;
}

std::string systemProperty(JNIEnv *env, const char *keyValue) {
    jclass clazz = env->FindClass("android/os/SystemProperties");
    if (clazz == nullptr) {
        env->ExceptionClear();
        return "";
    }
    jmethodID get = env->GetStaticMethodID(
        clazz,
        "get",
        "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;");
    if (get == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(clazz);
        return "";
    }

    jstring key = newString(env, keyValue);
    jstring fallback = newString(env, "");
    auto value = static_cast<jstring>(env->CallStaticObjectMethod(clazz, get, key, fallback));
    std::string out = env->ExceptionCheck() ? "" : jstringToString(env, value);
    if (env->ExceptionCheck()) env->ExceptionClear();

    if (value != nullptr) env->DeleteLocalRef(value);
    env->DeleteLocalRef(fallback);
    env->DeleteLocalRef(key);
    env->DeleteLocalRef(clazz);
    return out;
}

std::string timezoneId(JNIEnv *env) {
    jclass timeZoneClass = env->FindClass("java/util/TimeZone");
    jmethodID getDefault = timeZoneClass == nullptr ? nullptr : env->GetStaticMethodID(
        timeZoneClass,
        "getDefault",
        "()Ljava/util/TimeZone;");
    if (getDefault == nullptr) {
        env->ExceptionClear();
        if (timeZoneClass != nullptr) env->DeleteLocalRef(timeZoneClass);
        return "";
    }

    jobject timeZone = env->CallStaticObjectMethod(timeZoneClass, getDefault);
    if (env->ExceptionCheck() || timeZone == nullptr) {
        env->ExceptionClear();
        env->DeleteLocalRef(timeZoneClass);
        return "";
    }

    jclass instanceClass = env->GetObjectClass(timeZone);
    jmethodID getId = instanceClass == nullptr ? nullptr : env->GetMethodID(
        instanceClass,
        "getID",
        "()Ljava/lang/String;");
    std::string out;
    if (getId != nullptr) {
        auto value = static_cast<jstring>(env->CallObjectMethod(timeZone, getId));
        out = env->ExceptionCheck() ? "" : jstringToString(env, value);
        if (env->ExceptionCheck()) env->ExceptionClear();
        if (value != nullptr) env->DeleteLocalRef(value);
    } else {
        env->ExceptionClear();
    }

    if (instanceClass != nullptr) env->DeleteLocalRef(instanceClass);
    env->DeleteLocalRef(timeZone);
    env->DeleteLocalRef(timeZoneClass);
    return out;
}

long long nowMs() {
    using namespace std::chrono;
    return duration_cast<milliseconds>(system_clock::now().time_since_epoch()).count();
}

std::string isoNow() {
    std::time_t now = std::time(nullptr);
    std::tm local{};
    localtime_r(&now, &local);
    char buffer[40]{};
    std::strftime(buffer, sizeof(buffer), "%Y-%m-%dT%H:%M:%S%z", &local);
    return buffer;
}

int timezoneOffsetMinutes() {
    std::time_t now = std::time(nullptr);
    std::tm local{};
    std::tm gmt{};
    localtime_r(&now, &local);
    gmtime_r(&now, &gmt);
    return static_cast<int>(std::difftime(std::mktime(&local), std::mktime(&gmt)) / 60);
}

std::string randomHex(size_t count) {
    static std::random_device rd;
    static std::mt19937 gen(rd());
    static std::uniform_int_distribution<int> dist(0, 15);
    std::ostringstream out;
    for (size_t i = 0; i < count; ++i) {
        out << std::hex << dist(gen);
    }
    return out.str();
}

std::string sessionRef() {
    std::ostringstream out;
    out << std::hex << nowMs() << "-" << randomHex(16);
    return out.str();
}

std::string lower(std::string value) {
    std::transform(value.begin(), value.end(), value.begin(), [](unsigned char c) {
        return static_cast<char>(std::tolower(c));
    });
    return value;
}

bool contains(const std::string &value, const std::string &needle) {
    return lower(value).find(lower(needle)) != std::string::npos;
}

void addReason(std::vector<std::string> *reasons, int *score, bool condition, int weight, const char *reason) {
    if (!condition) return;
    *score += weight;
    reasons->push_back(reason);
}

std::string join(const std::vector<std::string> &values, const char *separator) {
    std::ostringstream out;
    for (size_t i = 0; i < values.size(); ++i) {
        if (i > 0) out << separator;
        out << values[i];
    }
    return out.str();
}

struct EmulatorReport {
    int score = 0;
    std::string likely = "false";
    std::string reasons;
};

EmulatorReport emulatorReport(JNIEnv *env, const std::string &androidIdValue) {
    std::string fingerprint = staticStringField(env, "android/os/Build", "FINGERPRINT");
    std::string model = staticStringField(env, "android/os/Build", "MODEL");
    std::string manufacturer = staticStringField(env, "android/os/Build", "MANUFACTURER");
    std::string brand = staticStringField(env, "android/os/Build", "BRAND");
    std::string device = staticStringField(env, "android/os/Build", "DEVICE");
    std::string product = staticStringField(env, "android/os/Build", "PRODUCT");
    std::string hardware = staticStringField(env, "android/os/Build", "HARDWARE");
    std::string qemu = systemProperty(env, "ro.kernel.qemu");

    EmulatorReport report;
    std::vector<std::string> reasons;
    addReason(&reasons, &report.score, contains(fingerprint, "generic"), 2, "fingerprint_generic");
    addReason(&reasons, &report.score, contains(fingerprint, "test-keys"), 1, "fingerprint_test_keys");
    addReason(&reasons, &report.score, contains(model, "sdk") || contains(model, "emulator"), 2, "model_emulator");
    addReason(&reasons, &report.score, contains(model, "android sdk built for"), 2, "model_android_sdk");
    addReason(&reasons, &report.score, contains(manufacturer, "genymotion"), 2, "manufacturer_genymotion");
    addReason(&reasons, &report.score, contains(brand, "generic") && contains(device, "generic"), 2, "generic_brand_device");
    addReason(&reasons, &report.score, contains(product, "sdk") || contains(product, "vbox") || contains(product, "nox"), 2, "product_emulator");
    addReason(&reasons, &report.score, contains(hardware, "goldfish") || contains(hardware, "ranchu"), 3, "hardware_qemu");
    addReason(&reasons, &report.score, contains(hardware, "vbox") || contains(hardware, "nox"), 3, "hardware_virtualized");
    addReason(&reasons, &report.score, qemu == "1", 3, "qemu_property");
    addReason(&reasons, &report.score, androidIdValue == "9774d56d682e549c", 1, "legacy_emulator_android_id");

    report.likely = report.score >= 3 ? "true" : "false";
    report.reasons = reasons.empty() ? "none" : join(reasons, ",");
    return report;
}

struct TimeReport {
    std::string check = "ok";
    std::string reasons = "none";
};

TimeReport timeReport(long long wallTimeMs, long long elapsedRealtimeMs, int offsetMinutes) {
    TimeReport report;
    std::vector<std::string> reasons;
    if (wallTimeMs < 1704067200000LL) {
        reasons.push_back("wall_time_before_2024");
    }
    if (wallTimeMs > 4102444800000LL) {
        reasons.push_back("wall_time_after_2100");
    }
    if (elapsedRealtimeMs <= 0) {
        reasons.push_back("elapsed_realtime_unavailable");
    }
    if (offsetMinutes < -720 || offsetMinutes > 840) {
        reasons.push_back("timezone_offset_out_of_range");
    }

    if (!reasons.empty()) {
        report.check = "warning";
        report.reasons = join(reasons, ",");
    }
    return report;
}

std::string jsonEscape(const std::string &value) {
    std::ostringstream out;
    for (unsigned char c : value) {
        switch (c) {
            case '"':
                out << "\\\"";
                break;
            case '\\':
                out << "\\\\";
                break;
            case '\b':
                out << "\\b";
                break;
            case '\f':
                out << "\\f";
                break;
            case '\n':
                out << "\\n";
                break;
            case '\r':
                out << "\\r";
                break;
            case '\t':
                out << "\\t";
                break;
            default:
                if (c < 0x20) {
                    const char hex[] = "0123456789abcdef";
                    out << "\\u00" << hex[(c >> 4) & 0x0F] << hex[c & 0x0F];
                } else {
                    out << c;
                }
        }
    }
    return out.str();
}

std::string fieldsToJson(const Fields &fields) {
    std::ostringstream out;
    out << "{";
    for (size_t i = 0; i < fields.size(); ++i) {
        if (i > 0) out << ",";
        out << "\"" << jsonEscape(fields[i].first) << "\":\"" << jsonEscape(fields[i].second) << "\"";
    }
    out << "}";
    return out.str();
}

char *copyToCString(const std::string &value) {
    auto *buffer = static_cast<char *>(std::malloc(value.size() + 1));
    if (buffer == nullptr) return nullptr;
    std::memcpy(buffer, value.c_str(), value.size() + 1);
    return buffer;
}

Fields unavailableFields(const char *status) {
    return {
        {kNativeReady, "false"},
        {kCollectorTransport, "n0"},
        {kFfiStatus, status},
        {kJvmBridgeStatus, "missing"},
        {kAppId, ""},
        {kUid, ""},
        {kDeviceId, ""},
        {kAdId, ""},
        {kAdIdStatus, "n1"},
        {kPushToken, ""},
        {kReferer, ""},
        {kRefererStatus, "n1"},
        {kOneLink, ""},
        {kNaming, ""},
        {kUserAgent, ""},
        {kDeviceModel, ""},
        {kAndroidId, ""},
        {kAppVersion, ""},
        {kDeviceTimeMs, std::to_string(nowMs())},
        {kDeviceTimeIso, isoNow()},
        {kDeviceTimezoneOffsetMinutes, std::to_string(timezoneOffsetMinutes())},
        {kSessionRef, sessionRef()},
        {kTimeCheck, "warning"},
        {kTimeCheckReasons, "n2"},
        {kElapsedRealtimeMs, "0"},
        {kUptimeMillis, "0"},
        {kTimezoneId, ""},
        {kIsLikelyEmulator, ""},
        {kEmulatorScore, ""},
        {kEmulatorReasons, ""},
        {kBuildFingerprint, ""},
        {kBuildHardware, ""},
        {kBuildProduct, ""},
    };
}

Fields collectFields(JNIEnv *env, jobject context) {
    if (env == nullptr || context == nullptr) {
        return unavailableFields("context_missing");
    }

    std::string appId = packageName(env, context);
    std::string androidIdValue = androidId(env, context);
    std::string manufacturer = staticStringField(env, "android/os/Build", "MANUFACTURER");
    std::string model = staticStringField(env, "android/os/Build", "MODEL");
    std::string deviceModel = manufacturer.empty() ? model : manufacturer + " " + model;
    std::string fallbackUserAgent = appId.empty() ? "android" : appId + " (android)";
    std::string uid = bridgeString(env, "v0", context, androidIdValue);
    long long wallTime = nowMs();
    int offset = timezoneOffsetMinutes();
    long long elapsed = staticLongMethod(env, "android/os/SystemClock", "elapsedRealtime");
    long long uptime = staticLongMethod(env, "android/os/SystemClock", "uptimeMillis");
    EmulatorReport emulator = emulatorReport(env, androidIdValue);
    TimeReport time = timeReport(wallTime, elapsed, offset);
    AdIdReport adId = advertisingId(env, context);
    std::string refererValue = bridgeString(env, "v1", context);
    std::string refererStatusValue = bridgeString(env, "v2", context);
    if (refererStatusValue.empty()) {
        refererStatusValue = "e1";
    }
    refererStatusValue += ":s=c1";

    return {
        {kNativeReady, "true"},
        {kCollectorTransport, "n0"},
        {kFfiStatus, "ok"},
        {kJvmBridgeStatus, bridgeStatus(env)},
        {kAppId, appId},
        {kUid, uid},
        {kDeviceId, ""},
        {kAdId, adId.value},
        {kAdIdStatus, adId.status},
        {kPushToken, bridgeString(env, "v3", context)},
        {kReferer, refererValue},
        {kRefererStatus, refererStatusValue},
        {kOneLink, ""},
        {kNaming, ""},
        {kUserAgent, userAgent(env, context, fallbackUserAgent)},
        {kDeviceModel, deviceModel},
        {kAndroidId, androidIdValue},
        {kAppVersion, appVersion(env, context, appId)},
        {kDeviceTimeMs, std::to_string(wallTime)},
        {kDeviceTimeIso, isoNow()},
        {kDeviceTimezoneOffsetMinutes, std::to_string(offset)},
        {kSessionRef, sessionRef()},
        {kTimeCheck, time.check},
        {kTimeCheckReasons, time.reasons},
        {kElapsedRealtimeMs, std::to_string(elapsed)},
        {kUptimeMillis, std::to_string(uptime)},
        {kTimezoneId, timezoneId(env)},
        {kIsLikelyEmulator, emulator.likely},
        {kEmulatorScore, std::to_string(emulator.score)},
        {kEmulatorReasons, emulator.reasons},
        {kBuildFingerprint, staticStringField(env, "android/os/Build", "FINGERPRINT")},
        {kBuildHardware, staticStringField(env, "android/os/Build", "HARDWARE")},
        {kBuildProduct, staticStringField(env, "android/os/Build", "PRODUCT")},
    };
}

std::string configuredEndpoint(JNIEnv *env) {
    if (kC1 == 0 || kC4 != 8 || kC7 != 8) {
        return "";
    }

    std::vector<unsigned char> cipherBytes = decodeConfiguredBytes(
        kC0,
        kC1,
        kC2);
    std::vector<unsigned char> keyBytes = decodeConfiguredBytes(
        kC3,
        kC4,
        kC5);
    std::vector<unsigned char> ivBytes = decodeConfiguredBytes(
        kC6,
        kC7,
        kC8);

    std::string endpoint = decryptEndpointWithPlatformCipher(env, cipherBytes, keyBytes, ivBytes);
    auto uriStart = endpoint.find("http");
    if (uriStart != std::string::npos && uriStart > 0) {
        endpoint = endpoint.substr(uriStart);
    }
    while (!endpoint.empty() && std::isspace(static_cast<unsigned char>(endpoint.back()))) {
        endpoint.pop_back();
    }
    return endpoint;
}

}  // namespace

extern "C"
JNIEXPORT jint JNICALL
JNI_OnLoad(JavaVM *vm, void *) {
    g_vm = vm;

    JNIEnv *env = nullptr;
    if (vm->GetEnv(reinterpret_cast<void **>(&env), JNI_VERSION_1_6) == JNI_OK && env != nullptr) {
        cacheBridgeClass(env);
    }

    return JNI_VERSION_1_6;
}

extern "C"
JNIEXPORT void JNICALL
Java_com_cluckchick_rom_Fsh_i0(JNIEnv *env, jobject, jobject context) {
    std::lock_guard<std::mutex> lock(g_state_mutex);
    if (g_app_context != nullptr) {
        env->DeleteGlobalRef(g_app_context);
        g_app_context = nullptr;
    }
    if (g_class_loader != nullptr) {
        env->DeleteGlobalRef(g_class_loader);
        g_class_loader = nullptr;
        g_load_class_method = nullptr;
    }
    if (context != nullptr) {
        g_app_context = env->NewGlobalRef(context);

        jclass contextClass = env->GetObjectClass(context);
        jmethodID getClassLoader = contextClass == nullptr ? nullptr : env->GetMethodID(
            contextClass,
            "getClassLoader",
            "()Ljava/lang/ClassLoader;");
        if (getClassLoader != nullptr) {
            jobject classLoader = env->CallObjectMethod(context, getClassLoader);
            if (!env->ExceptionCheck() && classLoader != nullptr) {
                jclass classLoaderClass = env->GetObjectClass(classLoader);
                g_load_class_method = classLoaderClass == nullptr ? nullptr : env->GetMethodID(
                    classLoaderClass,
                    "loadClass",
                    "(Ljava/lang/String;)Ljava/lang/Class;");
                if (g_load_class_method != nullptr) {
                    g_class_loader = env->NewGlobalRef(classLoader);
                } else {
                    env->ExceptionClear();
                }
                if (classLoaderClass != nullptr) env->DeleteLocalRef(classLoaderClass);
            } else {
                env->ExceptionClear();
            }
            if (classLoader != nullptr) env->DeleteLocalRef(classLoader);
        } else {
            env->ExceptionClear();
        }
        if (contextClass != nullptr) env->DeleteLocalRef(contextClass);
    }
    if (g_bridge_class == nullptr) {
        jclass bridge = nullptr;
        if (g_class_loader != nullptr && g_load_class_method != nullptr) {
            jstring name = newString(env, "com.cluckchick.rom.Ntv");
            auto loaded = static_cast<jclass>(
                env->CallObjectMethod(g_class_loader, g_load_class_method, name));
            if (!env->ExceptionCheck()) {
                bridge = loaded;
            } else {
                env->ExceptionClear();
            }
            env->DeleteLocalRef(name);
        }
        if (bridge == nullptr) {
            bridge = env->FindClass("com/cluckchick/rom/Ntv");
        }
        if (bridge != nullptr) {
            g_bridge_class = static_cast<jclass>(env->NewGlobalRef(bridge));
            env->DeleteLocalRef(bridge);
        } else {
            env->ExceptionClear();
        }
    }
}

extern "C" __attribute__((visibility("default")))
char *c0() {
    bool didAttach = false;
    JNIEnv *env = envForCurrentThread(&didAttach);
    if (env == nullptr) {
        return copyToCString(fieldsToJson(unavailableFields("jni_unavailable")));
    }

    jobject context = appContextLocalRef(env);
    Fields fields = collectFields(env, context);
    if (context != nullptr) env->DeleteLocalRef(context);
    detachIfNeeded(didAttach);

    return copyToCString(fieldsToJson(fields));
}

extern "C" __attribute__((visibility("default")))
char *c1() {
    bool didAttach = false;
    JNIEnv *env = envForCurrentThread(&didAttach);
    std::string endpoint = env == nullptr ? "" : configuredEndpoint(env);
    detachIfNeeded(didAttach);
    return copyToCString(endpoint);
}

extern "C" __attribute__((visibility("default")))
void c2(char *value) {
    std::free(value);
}
