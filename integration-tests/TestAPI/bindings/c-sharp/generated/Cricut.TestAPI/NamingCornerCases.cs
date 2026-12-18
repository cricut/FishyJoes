using Cricut.FishyJoesRuntime;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System;
using static Cricut.FishyJoesRuntime.Utilities;

namespace Cricut.TestAPI {
    /// <summary>
    /// <!-- FishyJoes.export(NamingCornerCases) -->
    /// </summary>
    public record NamingCornerCases {
        private NamingCornerCases() {}

        /// <summary>
        /// <!-- FishyJoes.export(class) -->
        /// </summary>
        public static nint Class {
            get {
                return Check((out CreatedRef exn) =>
                    __iota_get_TestAPI_NamingCornerCases_class(Loader.env, out exn)
                );
            }
        }

        [DllImport("TestAPI-iota", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        private static extern nint __iota_get_TestAPI_NamingCornerCases_class(IntPtr envRef, out CreatedRef exn);

        /// <summary>
        /// <!-- FishyJoes.export(__dunder__) -->
        /// </summary>
        public static nint __dunder__ {
            get {
                return Check((out CreatedRef exn) =>
                    __iota_get_TestAPI_NamingCornerCases___dunder__(Loader.env, out exn)
                );
            }
        }

        [DllImport("TestAPI-iota", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        private static extern nint __iota_get_TestAPI_NamingCornerCases___dunder__(IntPtr envRef, out CreatedRef exn);

        /// <summary>
        /// <!-- FishyJoes.export(_leadingUnderscore) -->
        /// </summary>
        public static nint _leadingUnderscore {
            get {
                return Check((out CreatedRef exn) =>
                    __iota_get_TestAPI_NamingCornerCases__leadingUnderscore(Loader.env, out exn)
                );
            }
        }

        [DllImport("TestAPI-iota", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        private static extern nint __iota_get_TestAPI_NamingCornerCases__leadingUnderscore(IntPtr envRef, out CreatedRef exn);

        /// <summary>
        /// <!-- FishyJoes.export(from) -->
        /// </summary>
        public static string From(
        ) {
            return Check((out CreatedRef _exn) => __iota_TestAPI_NamingCornerCases_from(Loader.env, out _exn)).Consume<string>();
        }

        [DllImport("TestAPI-iota", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        private static extern CreatedRef __iota_TestAPI_NamingCornerCases_from(
            IntPtr envRef,
            out CreatedRef exn
        );

        /// <summary>
        /// <!-- FishyJoes.export(keywordArgs) -->
        /// </summary>
        public static nint KeywordArgs(
            nint _class,
            nint list
        ) {
            return Check((out CreatedRef _exn) => __iota_TestAPI_NamingCornerCases_keywordArgs(Loader.env, _class, list, out _exn));
        }

        [DllImport("TestAPI-iota", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        private static extern nint __iota_TestAPI_NamingCornerCases_keywordArgs(
            IntPtr envRef,
            nint _class,
            nint list,
            out CreatedRef exn
        );

        /// <summary>
        /// <para>A type to test name shadowing</para>
        /// <!-- FishyJoes.export(NamingCornerCases.Shade) -->
        /// </summary>
        public record Shade {

            public Shade(
            ) {
            }

            static Shade() { _TypeSetup._ensureLoaded(); }
        }

        /// <summary>
        /// <!-- FishyJoes.export(NamingCornerCases.ShadowBox) -->
        /// </summary>
        public record ShadowBox {
            private ShadowBox() {}

            public sealed record Shade(
                Cricut.TestAPI.NamingCornerCases.Shade ShadeValue
            ) : ShadowBox;

            static ShadowBox() { _TypeSetup._ensureLoaded(); }
        }
        static NamingCornerCases() { _TypeSetup._ensureLoaded(); }
    }
}
