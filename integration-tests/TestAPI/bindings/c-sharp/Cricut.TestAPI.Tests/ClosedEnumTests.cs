using System.Threading.Tasks;
using Xunit;

namespace Cricut.TestAPI.Tests {
    [Collection("root")]
    public class ClosedEnumTests {
        // ClosedMode is a record with a private constructor, so C# code cannot build a case the library does not know.
        [Fact]
        async Task testValidValues() {
            Assert.Equal("a", ClosedEnums.TakeSync(new ClosedMode.A()));
            Assert.Equal("b", ClosedEnums.TakeHolder(new ClosedModeHolder(new ClosedMode.B())));
            Assert.Equal("a", await ClosedEnums.TakeAsync(new ClosedMode.A()));
            Assert.Equal("got b", await ClosedEnums.CallClosure(async () => new ClosedMode.B()));
        }
    }
}
