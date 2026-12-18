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

/// <!-- FishyJoes.export(ClosedModeHolder) -->
class ClosedModeHolder {
    TestAPI.ClosedMode mode;

    ClosedModeHolder({
        required TestAPI.ClosedMode mode
    }):
        this.mode = mode;

    static CreatedRef ffi_constructor(
        ConsumedRef mode,
        OutCreatedRef exn
    ) => catchingRef(exn, () =>
        createRef(ClosedModeHolder(
            mode: consumeRef(mode),
        ))
    );
    @override
    String toString() => 'TestAPI.ClosedModeHolder(mode: $mode)';

    static CreatedRef ffi_get_mode(
        UnownedRef obj,
        OutCreatedRef exn
    ) => catchingRef(exn, () =>
        createRef(
            peekRef<ClosedModeHolder>(obj).mode
        )
    );
    static void ffi_set_mode(
        UnownedRef obj,
        ConsumedRef newValue,
        OutCreatedRef exn
    ) => catching(exn, () {
        peekRef<ClosedModeHolder>(obj).mode = consumeRef<TestAPI.ClosedMode>(newValue);
    });

    @override
    bool operator ==(Object other) {
        return identical(other, this) ||
        (
            other.runtimeType == runtimeType &&
            other is ClosedModeHolder &&
            (
                const DeepCollectionEquality().equals(other.mode, mode)
            )
        );
    }

    @override
    int get hashCode => Object.hash(
        runtimeType,
        const DeepCollectionEquality().hash(mode)
    );

    ClosedModeHolder copyWith({
        TestAPI.ClosedMode? mode
    }) => ClosedModeHolder(
        mode: mode ?? this.mode
    );
}
