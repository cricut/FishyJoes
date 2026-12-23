import { Shapes } from 'Shapes';

test('Shapes', () => {
    expect(Shapes.Geometry.name).toEqual('Shapes');
    expect(Shapes.Geometry.squareArea(3)).toEqual(9);
});
