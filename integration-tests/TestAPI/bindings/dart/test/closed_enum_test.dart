import 'package:cricut_testapi/testapi.dart';
import 'package:test/test.dart';

void main() {
  setUp(() {
      final _ = ensureLoaded;
  });

  // ClosedMode is a sealed class, so Dart code cannot build a case the library does not know.
  group('ClosedEnumTests', () {
      test('testValidValues', () async {
          expect(ClosedEnums.takeSync(const ClosedMode_A()), equals('a'));
          expect(ClosedEnums.takeHolder(ClosedModeHolder(mode: const ClosedMode_B())), equals('b'));
          expect(await ClosedEnums.takeAsync(const ClosedMode_A()), equals('a'));
          expect(await ClosedEnums.callClosure(() async => const ClosedMode_B()), equals('got b'));
      });
  });
}
