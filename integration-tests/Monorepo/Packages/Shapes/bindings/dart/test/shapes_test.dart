import 'package:cricut_shapes/shapes.dart';
import 'package:test/test.dart';

void main() {
  setUp(() {
      final _ = ensureLoaded;
  });

  test('shapes', () {
      expect(Geometry.name, equals('Shapes'));
      expect(Geometry.squareArea(3), equals(9));
  });
}
