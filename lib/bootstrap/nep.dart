import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

typedef _NativeEndpoint = Pointer<Char> Function();
typedef _DartEndpoint = Pointer<Char> Function();
typedef _NativeFreeString = Void Function(Pointer<Char>);
typedef _DartFreeString = void Function(Pointer<Char>);

Future<String> nwe() async {
  if (Platform.isAndroid) {
    return Isolate.run(_resolveNativeWorkerEndpointSync);
  }
  return '';
}

String _resolveNativeWorkerEndpointSync() {
  if (!Platform.isAndroid) {
    return '';
  }

  try {
    final library = DynamicLibrary.open('libcfx.so');
    final endpoint = library.lookupFunction<_NativeEndpoint, _DartEndpoint>(
      'c1',
    );
    final free = library.lookupFunction<_NativeFreeString, _DartFreeString>(
      'c2',
    );

    final pointer = endpoint();
    if (pointer == nullptr) {
      return '';
    }

    try {
      return _nativeCStringToDart(pointer).trim();
    } finally {
      free(pointer);
    }
  } catch (_) {
    return '';
  }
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

    if (index > 16 * 1024) {
      throw StateError('Native endpoint is larger than 16 KB');
    }
  }

  return String.fromCharCodes(bytes);
}
