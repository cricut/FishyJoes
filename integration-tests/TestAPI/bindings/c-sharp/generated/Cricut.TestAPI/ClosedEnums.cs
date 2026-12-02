using Cricut.FishyJoesRuntime;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System;
using static Cricut.FishyJoesRuntime.Utilities;

namespace Cricut.TestAPI {
    /// <summary>
    /// <!-- FishyJoes.export(ClosedEnums) -->
    /// </summary>
    public record ClosedEnums {
        private ClosedEnums() {}

        /// <summary>
        /// <!-- FishyJoes.export(takeSync) -->
        /// </summary>
        public static string TakeSync(
            Cricut.TestAPI.ClosedMode mode
        ) {
            using var _modeHandle = new GCRef(mode);
            return Check((out CreatedRef _exn) => __iota_TestAPI_ClosedEnums_takeSync(Loader.env, _modeHandle.ptr, out _exn)).Consume<string>();
        }

        [DllImport("TestAPI-iota", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        private static extern CreatedRef __iota_TestAPI_ClosedEnums_takeSync(
            IntPtr envRef,
            UnownedRef mode,
            out CreatedRef exn
        );

        /// <summary>
        /// <!-- FishyJoes.export(takeHolder) -->
        /// </summary>
        public static string TakeHolder(
            Cricut.TestAPI.ClosedModeHolder holder
        ) {
            using var _holderHandle = new GCRef(holder);
            return Check((out CreatedRef _exn) => __iota_TestAPI_ClosedEnums_takeHolder(Loader.env, _holderHandle.ptr, out _exn)).Consume<string>();
        }

        [DllImport("TestAPI-iota", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        private static extern CreatedRef __iota_TestAPI_ClosedEnums_takeHolder(
            IntPtr envRef,
            UnownedRef holder,
            out CreatedRef exn
        );

        /// <summary>
        /// <!-- FishyJoes.export(takeAsync) -->
        /// </summary>
        public static System.Threading.Tasks.Task<string> TakeAsync(
            Cricut.TestAPI.ClosedMode mode
        ) {
            using var _modeHandle = new GCRef(mode);
            return Check((out CreatedRef _exn) => __iota_TestAPI_ClosedEnums_takeAsync(Loader.env, _modeHandle.ptr, out _exn)).Consume<System.Threading.Tasks.Task<string>>();
        }

        [DllImport("TestAPI-iota", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        private static extern CreatedRef __iota_TestAPI_ClosedEnums_takeAsync(
            IntPtr envRef,
            UnownedRef mode,
            out CreatedRef exn
        );

        /// <summary>
        /// <para>The host closure returns the enum, so a host value crosses into Swift on the way out of the closure.</para>
        /// <!-- FishyJoes.export(callClosure) -->
        /// </summary>
        public static System.Threading.Tasks.Task<string> CallClosure(
            System.Func<System.Threading.Tasks.Task<Cricut.TestAPI.ClosedMode>> closure
        ) {
            using var _closureHandle = new GCRef(closure);
            return Check((out CreatedRef _exn) => __iota_TestAPI_ClosedEnums_callClosure(Loader.env, _closureHandle.ptr, out _exn)).Consume<System.Threading.Tasks.Task<string>>();
        }

        [DllImport("TestAPI-iota", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        private static extern CreatedRef __iota_TestAPI_ClosedEnums_callClosure(
            IntPtr envRef,
            UnownedRef closure,
            out CreatedRef exn
        );

        static ClosedEnums() { _TypeSetup._ensureLoaded(); }
    }
}
