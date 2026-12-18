part of 'loader.dart';

typedef _StringGetLengthMethod = ffi.Int Function(UnownedRef obj, OutCreatedRef exn);
typedef _StringGetUtf16Method = ffi.Void Function(UnownedRef obj, ffi.Pointer<ffi.Uint16>, OutCreatedRef exn);
typedef _StringConstructor = CreatedRef Function(ffi.Pointer<ffi.Uint16>, ffi.Int, OutCreatedRef exn);
typedef _Swift_String_setup<R> =
    R Function(
      Env env,
      ffi.Pointer<ffi.NativeFunction<_StringGetLengthMethod>> getLengthMethod,
      ffi.Pointer<ffi.NativeFunction<_StringGetUtf16Method>> getUtf16Method,
      ffi.Pointer<ffi.NativeFunction<_StringConstructor>> constructor,
    );

typedef _DataGetLengthMethod = ffi.Int32 Function(UnownedRef obj, OutCreatedRef exn);
typedef _DataGetBytesMethod = ffi.Void Function(UnownedRef obj, ffi.Pointer<ffi.Uint8> outBytes, OutCreatedRef exn);
typedef _DataConstructor = CreatedRef Function(ffi.Pointer<ffi.Uint8> bytes, ffi.Int32 length, OutCreatedRef exn);
typedef _FishyJoesCommonRuntime_Data_setup<R> =
    R Function(
      Env env,
      ffi.Pointer<ffi.NativeFunction<_DataGetLengthMethod>> getLengthMethod,
      ffi.Pointer<ffi.NativeFunction<_DataGetBytesMethod>> getBytesMethod,
      ffi.Pointer<ffi.NativeFunction<_DataConstructor>> constructor,
    );

typedef _UriAbsoluteURIMethod = CreatedRef Function(UnownedRef obj, OutCreatedRef exn);
typedef _UriConstructor = CreatedRef Function(ConsumedRef string, OutCreatedRef exn);
typedef _FishyJoesCommonRuntime_URL_setup<R> =
    R Function(
      Env env,
      ffi.Pointer<ffi.NativeFunction<_UriAbsoluteURIMethod>> absoluteURIMethod,
      ffi.Pointer<ffi.NativeFunction<_UriConstructor>> constructor,
    );

extension LoaderMisc on Loader {
  static int _stringGetLengthMethod(UnownedRef obj, OutCreatedRef exn) =>
      catching(exn, () => peekRef<String>(obj).length) ?? 0;

  static void _stringGetUtf16Method(UnownedRef obj, ffi.Pointer<ffi.Uint16> outUnits, OutCreatedRef exn) =>
      catching(exn, () {
        final codeUnits = peekRef<String>(obj).codeUnits;
        for (int i = 0; i < codeUnits.length; i++) {
          outUnits[i] = codeUnits[i];
        }
      });

  static CreatedRef _stringConstructor(ffi.Pointer<ffi.Uint16> codeUnits, int byteLength, OutCreatedRef exn) =>
      catchingRef(exn, () {
        final codeUnitList = codeUnits.asTypedList(byteLength ~/ 2);
        return createRef(String.fromCharCodes(codeUnitList));
      });

  static int _dataGetLengthMethod(UnownedRef obj, OutCreatedRef exn) =>
      catching(exn, () => peekRef<typed_data.Uint8List>(obj).lengthInBytes) ?? 0;

  static void _dataGetBytesMethod(UnownedRef obj, ffi.Pointer<ffi.Uint8> outBytes, OutCreatedRef exn) =>
      catching(exn, () {
        final data = peekRef<typed_data.Uint8List>(obj);
        outBytes.asTypedList(data.lengthInBytes).setAll(0, data.buffer.asUint8List());
      });

  static CreatedRef _dataConstructor(ffi.Pointer<ffi.Uint8> bytes, int length, OutCreatedRef exn) =>
      catchingRef(exn, () => createRef(typed_data.Uint8List.fromList(bytes.asTypedList(length))));

  static CreatedRef _uriAbsoluteURIMethod(UnownedRef obj, OutCreatedRef exn) => catchingRef(exn, () {
    final uri = peekRef<Uri>(obj);
    final absoluteURI = uri.toString();
    return createRef(absoluteURI);
  });

  static CreatedRef _uriConstructor(ConsumedRef string, OutCreatedRef exn) => catchingRef(exn, () {
    final uriString = consumeRef<String>(string);
    final uri = Uri.parse(uriString);
    return createRef(uri);
  });

  static void _setup(Env env) {
    Loader._dylib.lookupFunction<_Swift_String_setup<ffi.Void>, _Swift_String_setup<void>>('Swift_String_setup')(
      env,
      ffi.Pointer.fromFunction<_StringGetLengthMethod>(_stringGetLengthMethod, 0),
      ffi.Pointer.fromFunction<_StringGetUtf16Method>(_stringGetUtf16Method),
      ffi.Pointer.fromFunction<_StringConstructor>(_stringConstructor),
    );
    Loader._dylib.lookupFunction<_FishyJoesCommonRuntime_Data_setup<ffi.Void>, _FishyJoesCommonRuntime_Data_setup<void>>(
      'FishyJoesCommonRuntime_Data_setup',
    )(
      env,
      ffi.Pointer.fromFunction<_DataGetLengthMethod>(_dataGetLengthMethod, 0),
      ffi.Pointer.fromFunction<_DataGetBytesMethod>(_dataGetBytesMethod),
      ffi.Pointer.fromFunction<_DataConstructor>(_dataConstructor),
    );
    Loader._dylib.lookupFunction<_FishyJoesCommonRuntime_URL_setup<ffi.Void>, _FishyJoesCommonRuntime_URL_setup<void>>('FishyJoesCommonRuntime_URL_setup')(
      env,
      ffi.Pointer.fromFunction<_UriAbsoluteURIMethod>(_uriAbsoluteURIMethod),
      ffi.Pointer.fromFunction<_UriConstructor>(_uriConstructor),
    );
  }
}
