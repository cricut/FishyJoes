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

/// <!-- FishyJoes.export(NamingCornerCases.ShadowBox) -->
sealed class NamingCornerCases_ShadowBox {
    const factory NamingCornerCases_ShadowBox.shade(
        TestAPI.NamingCornerCases_Shade shadeValue
    ) = NamingCornerCases_ShadowBox_Shade;

    const NamingCornerCases_ShadowBox();

    static int enumDiscriminator(UnownedRef obj, OutCreatedRef exn) => check((exn) {
        final peekedObj = peekRef<NamingCornerCases_ShadowBox>(obj);
        if (peekedObj is NamingCornerCases_ShadowBox_Shade) { return 0; }
        else { throw UnsupportedError('Unknown NamingCornerCases_ShadowBox subclass'); }
    });

    static CreatedRef newShade(
        ConsumedRef _shadeValue,
        OutCreatedRef exn
    ) => catchingRef(exn, () =>
        createRef(NamingCornerCases_ShadowBox_Shade(
            consumeRef<TestAPI.NamingCornerCases_Shade>(_shadeValue),
        ))
    );

    static void extractShade(
        UnownedRef obj,
        OutCreatedRef _shadeValue,
        OutCreatedRef exn
    ) {
        catching(exn, () {
            final _self = peekRef<NamingCornerCases_ShadowBox_Shade>(obj);
            _shadeValue.value = createRef(_self.shadeValue);
        });
    }
}

class NamingCornerCases_ShadowBox_Shade extends NamingCornerCases_ShadowBox {
    const NamingCornerCases_ShadowBox_Shade(
        this.shadeValue
    );

    final TestAPI.NamingCornerCases_Shade shadeValue;

    @override
    bool operator ==(Object other) => identical(other, this) || (
        other.runtimeType == runtimeType
        && other is NamingCornerCases_ShadowBox_Shade
        && const DeepCollectionEquality().equals(other.shadeValue, shadeValue)
    );

    @override
    int get hashCode => Object.hash(
        runtimeType,
        const DeepCollectionEquality().hash(shadeValue)
    );

    @override
    String toString() => 'NamingCornerCases_ShadowBox.shade(shadeValue: $shadeValue)';

    NamingCornerCases_ShadowBox_Shade copyWith([
        TestAPI.NamingCornerCases_Shade? shadeValue
    ]) => NamingCornerCases_ShadowBox_Shade(
        shadeValue ?? this.shadeValue
    );
}
