import { TestAPI } from 'TestAPI';

test('ClosedEnumsValidValues', async () => {
    expect(TestAPI.ClosedEnums.takeSync('a')).toEqual('a')
    expect(TestAPI.ClosedEnums.takeHolder(new TestAPI.ClosedModeHolder('b'))).toEqual('b')
    await expect(TestAPI.ClosedEnums.takeAsync('a')).resolves.toEqual('a')
    await expect(TestAPI.ClosedEnums.callClosure(async () => 'b')).resolves.toEqual('got b')
});

// An unknown enum string is a compile error, so a correctly typed caller cannot send one.
// Sending one anyway (`as any`) traps in Swift (`fatalError` in TranslatedEnum.swift), so this test only checks the types and never calls.
test('ClosedEnumsRejectUnknownValuesAtCompileTime', () => {
    const neverCalled = () => {
        // @ts-expect-error 'zzz' is not a ClosedMode
        TestAPI.ClosedEnums.takeSync('zzz')
        // @ts-expect-error 'zzz' is not a ClosedMode
        new TestAPI.ClosedModeHolder('zzz')
        // @ts-expect-error 'zzz' is not a ClosedMode
        TestAPI.ClosedEnums.takeAsync('zzz')
        // @ts-expect-error a closure returning 'zzz' is not a () => Promise<ClosedMode>
        TestAPI.ClosedEnums.callClosure(async () => 'zzz')
        const widened: string = 'a'
        // @ts-expect-error string is wider than ClosedMode
        TestAPI.ClosedEnums.takeSync(widened)
    }
    // The checks above are compile-time; ts-jest fails the suite on a wrong or unused @ts-expect-error.
    expect(typeof neverCalled).toEqual('function')
});
