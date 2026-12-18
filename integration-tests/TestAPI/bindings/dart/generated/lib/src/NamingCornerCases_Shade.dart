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

/// A type to test name shadowing
/// <!-- FishyJoes.export(NamingCornerCases.Shade) -->
class NamingCornerCases_Shade {

    NamingCornerCases_Shade(
    );

    static CreatedRef ffi_constructor(
        OutCreatedRef exn
    ) => catchingRef(exn, () =>
        createRef(NamingCornerCases_Shade(
        ))
    );
    @override
    String toString() => 'TestAPI.NamingCornerCases_Shade()';

    @override
    bool operator ==(Object other) {
        return identical(other, this) ||
        (
            other.runtimeType == runtimeType &&
            other is NamingCornerCases_Shade
        );
    }

    @override
    int get hashCode => runtimeType.hashCode;

    NamingCornerCases_Shade copyWith() => NamingCornerCases_Shade();
}
