import './_exports.dart' as TestAPI;
import 'dart:ffi' as ffi;
import 'dart:typed_data' as typed_data;
import 'package:collection/collection.dart';
import 'package:ffi/ffi.dart' as ffi;
import 'package:fishyjoes_dart/runtime.dart' as FishyJoesRuntime;
import 'package:fishyjoes_dart/runtime.dart';
import 'package:fishyjoes_dart/utilities.dart' as utils;
import 'package:tuple/tuple.dart' as tuple;

// ignore_for_file: unused_import
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: no_leading_underscores_for_local_identifiers
// ignore_for_file: library_prefixes
// ignore_for_file: file_names
// ignore_for_file: annotate_overrides

/// <!-- FishyJoes.export(ClosedEnums) -->
class ClosedEnums {
    ClosedEnums._();

    static int enumDiscriminator(UnownedRef obj, OutCreatedRef exn) => check((exn) {
        throw UnsupportedError('This class is supposed to be uninhabited');
    });

    /// <!-- FishyJoes.export(takeSync) -->
    static String takeSync(
        TestAPI.ClosedMode mode,
    ) =>
        GCRef.using(mode, (_modeHandle) =>
            consumeCreatedRef<String>(check((OutCreatedRef _exn) => f__iota_TestAPI_ClosedEnums_takeSync(Loader.shared.env, _modeHandle.ptr, _exn)))
        )
    ;

    /// <!-- FishyJoes.export(takeHolder) -->
    static String takeHolder(
        TestAPI.ClosedModeHolder holder,
    ) =>
        GCRef.using(holder, (_holderHandle) =>
            consumeCreatedRef<String>(check((OutCreatedRef _exn) => f__iota_TestAPI_ClosedEnums_takeHolder(Loader.shared.env, _holderHandle.ptr, _exn)))
        )
    ;

    /// <!-- FishyJoes.export(takeAsync) -->
    static Future<String> takeAsync(
        TestAPI.ClosedMode mode,
    ) =>
        GCRef.using(mode, (_modeHandle) =>
            consumeCreatedRef<Future<String>>(check((OutCreatedRef _exn) => f__iota_TestAPI_ClosedEnums_takeAsync(Loader.shared.env, _modeHandle.ptr, _exn)))
        )
    ;

    /// The host closure returns the enum, so a host value crosses into Swift on the way out of the closure.
    /// <!-- FishyJoes.export(callClosure) -->
    static Future<String> callClosure(
        Future<TestAPI.ClosedMode> Function() closure,
    ) =>
        GCRef.using(closure, (_closureHandle) =>
            consumeCreatedRef<Future<String>>(check((OutCreatedRef _exn) => f__iota_TestAPI_ClosedEnums_callClosure(Loader.shared.env, _closureHandle.ptr, _exn)))
        )
    ;

    static late CreatedRef Function(
        Env env,
        UnownedRef closure,
        OutCreatedRef _exn
    ) f__iota_TestAPI_ClosedEnums_callClosure;
    static late CreatedRef Function(
        Env env,
        UnownedRef mode,
        OutCreatedRef _exn
    ) f__iota_TestAPI_ClosedEnums_takeAsync;
    static late CreatedRef Function(
        Env env,
        UnownedRef holder,
        OutCreatedRef _exn
    ) f__iota_TestAPI_ClosedEnums_takeHolder;
    static late CreatedRef Function(
        Env env,
        UnownedRef mode,
        OutCreatedRef _exn
    ) f__iota_TestAPI_ClosedEnums_takeSync;
}
