import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'upc.dart';

typedef _NativeCollectJson = Pointer<Char> Function();
typedef _DartCollectJson = Pointer<Char> Function();
typedef _NativeFreeString = Void Function(Pointer<Char>);
typedef _DartFreeString = void Function(Pointer<Char>);

Future<Map<String, String>> ncs() async {
  if (Platform.isAndroid) {
    return Isolate.run(_collectFfiSnapshot);
  }
  return _collectFfiSnapshot();
}

Map<String, String> spt(Map<String, String> snapshot, String token) {
  final cleanToken = token.trim();
  if (cleanToken.isEmpty) {
    return Map<String, String>.from(snapshot);
  }
  return <String, String>{...snapshot, Upk.pushToken: cleanToken};
}

Map<String, String> sfu(Map<String, String> snapshot, String uid) {
  final cleanUid = uid.trim();
  if (cleanUid.isEmpty) {
    return Map<String, String>.from(snapshot);
  }
  return <String, String>{...snapshot, Upk.uid: cleanUid};
}

Map<String, String> _collectFfiSnapshot() {
  if (!Platform.isAndroid) {
    return fsn('unsupported_platform');
  }

  try {
    final library = DynamicLibrary.open('libcfx.so');
    final collect = library
        .lookupFunction<_NativeCollectJson, _DartCollectJson>('c0');
    final free = library.lookupFunction<_NativeFreeString, _DartFreeString>(
      'c2',
    );

    final pointer = collect();
    if (pointer == nullptr) {
      return fsn('native_null_response');
    }

    try {
      final jsonText = _nativeCStringToDart(pointer);
      final decoded = jsonDecode(jsonText);
      if (decoded is! Map) {
        return fsn('invalid_native_json');
      }

      final normalized = <String, String>{
        for (final field in Upk.collectorFieldOrder) field: '',
      };
      decoded.forEach((key, value) {
        normalized[key.toString()] = value?.toString() ?? '';
      });
      return normalized;
    } finally {
      free(pointer);
    }
  } catch (e) {
    return fsn('ffi_error:$e');
  }
}

Map<String, String> fsn(String status) {
  final now = DateTime.now();
  return <String, String>{
    for (final field in Upk.collectorFieldOrder) field: '',
    Upk.nativeReady: 'false',
    Upk.collectorTransport: 'n0',
    Upk.ffiStatus: status,
    Upk.deviceTimeMs: now.millisecondsSinceEpoch.toString(),
    Upk.deviceTimeIso: now.toIso8601String(),
  };
}

String _nativeCStringToDart(Pointer<Char> pointer) {
  final bytes = <int>[];
  final data = pointer.cast<Uint8>();
  var index = 0;

  while (true) {
    final byte = (data + index).value;
    if (byte == 0) {
      break;
    }
    bytes.add(byte);
    index += 1;

    if (index > 1024 * 1024) {
      throw StateError('Native response is larger than 1 MB');
    }
  }

  return utf8.decode(bytes, allowMalformed: true);
}
