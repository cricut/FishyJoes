using Cricut.FishyJoesRuntime;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System;
using static Cricut.FishyJoesRuntime.Utilities;

namespace Cricut.TestAPI {
    /// <summary>
    /// <para>A closed enum with no payload. The host sends it into Swift; Swift never sees a case it does not know.</para>
    /// <!-- FishyJoes.export(ClosedMode) -->
    /// </summary>
    public record ClosedMode {
        private ClosedMode() {}

        public sealed record A : ClosedMode;

        public sealed record B : ClosedMode;

        static ClosedMode() { _TypeSetup._ensureLoaded(); }
    }
}
