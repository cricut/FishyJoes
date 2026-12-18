using System;
using System.Runtime.InteropServices;
using static Cricut.FishyJoesRuntime.Utilities;

namespace Cricut.FishyJoesRuntime {
    public partial class Loader {
        [DllImport("FishyJoesIotaRuntime", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        static extern void FishyJoesCommonRuntime_AttributeContainer_setup(
            IntPtr envRef,
            SwiftReference.ConstructorDelegate constructorMethod,
            out CreatedRef _exn
        );

        [DllImport("FishyJoesIotaRuntime", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        static extern void FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_setup(
            IntPtr envRef,
            SwiftReference.ConstructorDelegate constructorMethod,
            out CreatedRef _exn
        );

        [DllImport("FishyJoesIotaRuntime", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        static extern void FishyJoesCommonRuntime_AttributedString_setup(
            IntPtr envRef,
            SwiftReference.ConstructorDelegate constructorMethod,
            out CreatedRef _exn
        );

        [DllImport("FishyJoesIotaRuntime", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        static extern void FishyJoesCommonRuntime_AttributedString_CharacterView_setup(
            IntPtr envRef,
            SwiftReference.ConstructorDelegate constructorMethod,
            out CreatedRef _exn
        );

        [DllImport("FishyJoesIotaRuntime", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        static extern void FishyJoesCommonRuntime_AttributedString_Index_setup(
            IntPtr envRef,
            SwiftReference.ConstructorDelegate constructorMethod,
            out CreatedRef _exn
        );

        [DllImport("FishyJoesIotaRuntime", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        static extern void FishyJoesCommonRuntime_AttributedString_Runs_setup(
            IntPtr envRef,
            SwiftReference.ConstructorDelegate constructorMethod,
            out CreatedRef _exn
        );

        [DllImport("FishyJoesIotaRuntime", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        static extern void FishyJoesCommonRuntime_AttributedString_Runs_Index_setup(
            IntPtr envRef,
            SwiftReference.ConstructorDelegate constructorMethod,
            out CreatedRef _exn
        );

        [DllImport("FishyJoesIotaRuntime", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        static extern void FishyJoesCommonRuntime_AttributedString_Runs_Run_setup(
            IntPtr envRef,
            SwiftReference.ConstructorDelegate constructorMethod,
            out CreatedRef _exn
        );

        [DllImport("FishyJoesIotaRuntime", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        static extern void FishyJoesCommonRuntime_AttributedString_UnicodeScalarView_setup(
            IntPtr envRef,
            SwiftReference.ConstructorDelegate constructorMethod,
            out CreatedRef _exn
        );

        [DllImport("FishyJoesIotaRuntime", ExactSpelling = true, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
        static extern void FishyJoesCommonRuntime_AttributedSubstring_setup(
            IntPtr envRef,
            SwiftReference.ConstructorDelegate constructorMethod,
            out CreatedRef _exn
        );

        private static void setupAttributedString() {
            Once("setup_AttributeContainer", () => {
                // Console.WriteLine("setting up AttributeContainer...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_AttributeContainer_setup(
                    env,
                    bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {
                        return new CreatedRef(new Cricut.FishyJoesRuntime.AttributeContainer(ptr));
                    })),
                    out exn
                ));
            });
            Once("setup_AttributeContainer.FoundationAttributes", () => {
                // Console.WriteLine("setting up AttributeContainer.FoundationAttributes...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_setup(
                    env,
                    bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {
                        return new CreatedRef(new Cricut.FishyJoesRuntime.AttributeContainer.FoundationAttributes(ptr));
                    })),
                    out exn
                ));
            });
            Once("setup_AttributedString", () => {
                // Console.WriteLine("setting up AttributedString...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_AttributedString_setup(
                    env,
                    bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {
                        return new CreatedRef(new Cricut.FishyJoesRuntime.AttributedString(ptr));
                    })),
                    out exn
                ));
            });
            Once("setup_AttributedString.CharacterView", () => {
                // Console.WriteLine("setting up AttributedString.CharacterView...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_AttributedString_CharacterView_setup(
                    env,
                    bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {
                        return new CreatedRef(new Cricut.FishyJoesRuntime.AttributedString.CharacterView(ptr));
                    })),
                    out exn
                ));
            });
            Once("setup_AttributedString.Index", () => {
                // Console.WriteLine("setting up AttributedString.Index...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_AttributedString_Index_setup(
                    env,
                    bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {
                        return new CreatedRef(new Cricut.FishyJoesRuntime.AttributedString.Index(ptr));
                    })),
                    out exn
                ));
            });
            Once("setup_AttributedString.Runs", () => {
                // Console.WriteLine("setting up AttributedString.Runs...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_AttributedString_Runs_setup(
                    env,
                    bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {
                        return new CreatedRef(new Cricut.FishyJoesRuntime.AttributedString.RunsView(ptr));
                    })),
                    out exn
                ));
            });
            Once("setup_AttributedString.Runs.Index", () => {
                // Console.WriteLine("setting up AttributedString.Runs.Index...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_AttributedString_Runs_Index_setup(
                    env,
                    bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {
                        return new CreatedRef(new Cricut.FishyJoesRuntime.AttributedString.RunsView.Index(ptr));
                    })),
                    out exn
                ));
            });
            Once("setup_AttributedString.Runs.Run", () => {
                // Console.WriteLine("setting up AttributedString.Runs.Run...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_AttributedString_Runs_Run_setup(
                    env,
                    bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {
                        return new CreatedRef(new Cricut.FishyJoesRuntime.AttributedString.RunsView.Run(ptr));
                    })),
                    out exn
                ));
            });
            Once("setup_AttributedString.UnicodeScalarView", () => {
                // Console.WriteLine("setting up AttributedString.UnicodeScalarView...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_AttributedString_UnicodeScalarView_setup(
                    env,
                    bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {
                        return new CreatedRef(new Cricut.FishyJoesRuntime.AttributedString.UnicodeScalarView(ptr));
                    })),
                    out exn
                ));
            });
            Once("setup_AttributedSubstring", () => {
                // Console.WriteLine("setting up AttributedSubstring...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_AttributedSubstring_setup(
                    env,
                    bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {
                        return new CreatedRef(new Cricut.FishyJoesRuntime.AttributedSubstring(ptr));
                    })),
                    out exn
                ));
            });
            Once("setup_RangeConverter<FishyJoesCommonRuntime.AttributedString.Index>", () => {
                // Console.WriteLine("setting up Range<Index>...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_RangeConverter_setup<Cricut.FishyJoesRuntime.AttributedString.Index>(
                    env,
                    "RangeConverter<FishyJoesCommonRuntime.AttributedString.Index>",
                    out exn
                ));
            });
            Once("setup_RangeConverter<FishyJoesCommonRuntime.AttributedString.Runs.Index>", () => {
                // Console.WriteLine("setting up Range<Runs.Index>...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_RangeConverter_setup<Cricut.FishyJoesRuntime.AttributedString.RunsView.Index>(
                    env,
                    "RangeConverter<FishyJoesCommonRuntime.AttributedString.Runs.Index>",
                    out exn
                ));
            });
            Once("setup_ClosedRangeConverter<FishyJoesCommonRuntime.AttributedString.Index>", () => {
                // Console.WriteLine("setting up ClosedRange<Index>...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_ClosedRangeConverter_setup<Cricut.FishyJoesRuntime.AttributedString.Index>(
                    env,
                    "ClosedRangeConverter<FishyJoesCommonRuntime.AttributedString.Index>",
                    out exn
                ));
            });
            Once("setup_ClosedRangeConverter<FishyJoesCommonRuntime.AttributedString.Runs.Index>", () => {
                // Console.WriteLine("setting up ClosedRange<Runs.Index>...");
                Utilities.Check((out CreatedRef exn) => FishyJoesCommonRuntime_ClosedRangeConverter_setup<Cricut.FishyJoesRuntime.AttributedString.RunsView.Index>(
                    env,
                    "ClosedRangeConverter<FishyJoesCommonRuntime.AttributedString.Runs.Index>",
                    out exn
                ));
            });
        }
    }
}
