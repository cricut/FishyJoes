using Cricut.FishyJoesRuntime;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System;
using static Cricut.FishyJoesRuntime.Utilities;

namespace Cricut.TestAPI {
    /// <summary>
    /// <!-- FishyJoes.export(ClosedModeHolder) -->
    /// </summary>
    public record ClosedModeHolder {
        public Cricut.TestAPI.ClosedMode Mode { get; set; }

        public ClosedModeHolder(
            Cricut.TestAPI.ClosedMode Mode
        ) {
            this.Mode = Mode;
        }

        static ClosedModeHolder() { _TypeSetup._ensureLoaded(); }
    }
}
