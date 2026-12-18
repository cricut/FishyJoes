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

/// A closed enum with no payload. The host sends it into Swift; Swift never sees a case it does not know.
/// <!-- FishyJoes.export(ClosedMode) -->
sealed class ClosedMode {
    const factory ClosedMode.a(
    ) = ClosedMode_A;

    const factory ClosedMode.b(
    ) = ClosedMode_B;

    const ClosedMode();

    static int enumDiscriminator(UnownedRef obj, OutCreatedRef exn) => check((exn) {
        final peekedObj = peekRef<ClosedMode>(obj);
        if (peekedObj is ClosedMode_A) { return 0; }
        else if (peekedObj is ClosedMode_B) { return 1; }
        else { throw UnsupportedError('Unknown ClosedMode subclass'); }
    });

    static CreatedRef newA(
        OutCreatedRef exn
    ) => catchingRef(exn, () =>
        createRef(ClosedMode_A(
        ))
    );

    static void extractA(
        UnownedRef obj,
        OutCreatedRef exn
    ) {
        catching(exn, () {
            final _self = peekRef<ClosedMode_A>(obj);
        });
    }

    static CreatedRef newB(
        OutCreatedRef exn
    ) => catchingRef(exn, () =>
        createRef(ClosedMode_B(
        ))
    );

    static void extractB(
        UnownedRef obj,
        OutCreatedRef exn
    ) {
        catching(exn, () {
            final _self = peekRef<ClosedMode_B>(obj);
        });
    }
}

class ClosedMode_A extends ClosedMode {
    const ClosedMode_A();

    @override
    bool operator ==(Object other) => identical(other, this) || (
        other.runtimeType == runtimeType
        && other is ClosedMode_A
    );

    @override
    int get hashCode => runtimeType.hashCode;

    @override
    String toString() => 'ClosedMode.a()';

    ClosedMode_A copyWith() => ClosedMode_A();
}

class ClosedMode_B extends ClosedMode {
    const ClosedMode_B();

    @override
    bool operator ==(Object other) => identical(other, this) || (
        other.runtimeType == runtimeType
        && other is ClosedMode_B
    );

    @override
    int get hashCode => runtimeType.hashCode;

    @override
    String toString() => 'ClosedMode.b()';

    ClosedMode_B copyWith() => ClosedMode_B();
}
