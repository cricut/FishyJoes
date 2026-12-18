import typing

import fishyjoes_runtime
from fishyjoes_runtime._fishyjoesruntime_c_api import _fishyjoes_runtime_lib
from . import (
    _attribute_container_implementation as _AttributeContainer_impl,
    _attributed_string_implementation as _AttributedString_impl,
    _attributed_substring_implementation as _AttributedSubstring_impl,
)
from .attribute_container import _foundation_attributes_implementation as _attribute_container_FoundationAttributes_impl
from .attributed_string import (
    _character_view_implementation as _attributed_string_CharacterView_impl,
    _index_implementation as _attributed_string_Index_impl,
    _runs_implementation as _attributed_string_Runs_impl,
    _unicode_scalar_view_implementation as _attributed_string_UnicodeScalarView_impl,
)
from .attributed_string.runs import (
    _index_implementation as _attributed_string_runs_Index_impl,
    _run_implementation as _attributed_string_runs_Run_impl,
)

FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_setup: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    typing.Callable[
        [fishyjoes_runtime.ConsumedSwiftRef, fishyjoes_runtime.OutCreatedRef], fishyjoes_runtime.CreatedRef],
], None] = fishyjoes_runtime.raise_by_out_ref(
    getattr(_fishyjoes_runtime_lib, 'FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_setup'),
)
FishyJoesCommonRuntime_AttributedString_Runs_Index_setup: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    typing.Callable[
        [fishyjoes_runtime.ConsumedSwiftRef, fishyjoes_runtime.OutCreatedRef], fishyjoes_runtime.CreatedRef],
], None] = fishyjoes_runtime.raise_by_out_ref(
    getattr(_fishyjoes_runtime_lib, 'FishyJoesCommonRuntime_AttributedString_Runs_Index_setup'),
)
FishyJoesCommonRuntime_AttributedString_Runs_Run_setup: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    typing.Callable[
        [fishyjoes_runtime.ConsumedSwiftRef, fishyjoes_runtime.OutCreatedRef], fishyjoes_runtime.CreatedRef],
], None] = fishyjoes_runtime.raise_by_out_ref(
    getattr(_fishyjoes_runtime_lib, 'FishyJoesCommonRuntime_AttributedString_Runs_Run_setup'),
)
FishyJoesCommonRuntime_AttributedString_CharacterView_setup: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    typing.Callable[
        [fishyjoes_runtime.ConsumedSwiftRef, fishyjoes_runtime.OutCreatedRef], fishyjoes_runtime.CreatedRef],
], None] = fishyjoes_runtime.raise_by_out_ref(
    getattr(_fishyjoes_runtime_lib, 'FishyJoesCommonRuntime_AttributedString_CharacterView_setup'),
)
FishyJoesCommonRuntime_AttributedString_Index_setup: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    typing.Callable[
        [fishyjoes_runtime.ConsumedSwiftRef, fishyjoes_runtime.OutCreatedRef], fishyjoes_runtime.CreatedRef],
], None] = fishyjoes_runtime.raise_by_out_ref(
    getattr(_fishyjoes_runtime_lib, 'FishyJoesCommonRuntime_AttributedString_Index_setup'),
)
FishyJoesCommonRuntime_AttributedString_Runs_setup: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    typing.Callable[
        [fishyjoes_runtime.ConsumedSwiftRef, fishyjoes_runtime.OutCreatedRef], fishyjoes_runtime.CreatedRef],
], None] = fishyjoes_runtime.raise_by_out_ref(
    getattr(_fishyjoes_runtime_lib, 'FishyJoesCommonRuntime_AttributedString_Runs_setup'),
)
FishyJoesCommonRuntime_AttributedString_UnicodeScalarView_setup: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    typing.Callable[
        [fishyjoes_runtime.ConsumedSwiftRef, fishyjoes_runtime.OutCreatedRef], fishyjoes_runtime.CreatedRef],
], None] = fishyjoes_runtime.raise_by_out_ref(
    getattr(_fishyjoes_runtime_lib, 'FishyJoesCommonRuntime_AttributedString_UnicodeScalarView_setup'),
)
FishyJoesCommonRuntime_AttributeContainer_setup: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    typing.Callable[
        [fishyjoes_runtime.ConsumedSwiftRef, fishyjoes_runtime.OutCreatedRef], fishyjoes_runtime.CreatedRef],
], None] = fishyjoes_runtime.raise_by_out_ref(getattr(_fishyjoes_runtime_lib, 'FishyJoesCommonRuntime_AttributeContainer_setup'))
FishyJoesCommonRuntime_AttributedString_setup: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    typing.Callable[
        [fishyjoes_runtime.ConsumedSwiftRef, fishyjoes_runtime.OutCreatedRef], fishyjoes_runtime.CreatedRef],
], None] = fishyjoes_runtime.raise_by_out_ref(getattr(_fishyjoes_runtime_lib, 'FishyJoesCommonRuntime_AttributedString_setup'))
FishyJoesCommonRuntime_AttributedSubstring_setup: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    typing.Callable[
        [fishyjoes_runtime.ConsumedSwiftRef, fishyjoes_runtime.OutCreatedRef], fishyjoes_runtime.CreatedRef],
], None] = fishyjoes_runtime.raise_by_out_ref(getattr(_fishyjoes_runtime_lib, 'FishyJoesCommonRuntime_AttributedSubstring_setup'))

def setup_attributed_strings() -> None:
    with fishyjoes_runtime.CStringBag() as string_bag:
        @fishyjoes_runtime.eval_once_now(
            'setup_FishyJoesCommonRuntime.AttributeContainer.FishyJoesCommonRuntime',
        )  # type: ignore[unused-ignore,no-redef]
        def setup_FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes() -> None:
            # print(f"setting up FishyJoesCommonRuntime.AttributeContainer.FoundationAttributes")
            FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_setup(
                fishyjoes_runtime.Runtime.shared.env_ref,
                _attribute_container_FoundationAttributes_impl.ffi_new,
            )

        @fishyjoes_runtime.eval_once_now(
            'setup_FishyJoesCommonRuntime.AttributedString.Runs.Index',
        )  # type: ignore[unused-ignore,no-redef]
        def setup_FishyJoesCommonRuntime_AttributedString_Runs_Index() -> None:
            # print(f"setting up FishyJoesCommonRuntime.AttributedString.Runs.Index")
            FishyJoesCommonRuntime_AttributedString_Runs_Index_setup(
                fishyjoes_runtime.Runtime.shared.env_ref,
                _attributed_string_runs_Index_impl.ffi_new,
            )

        @fishyjoes_runtime.eval_once_now(
            'setup_FishyJoesCommonRuntime.AttributedString.Runs.Run',
        )  # type: ignore[unused-ignore,no-redef]
        def setup_FishyJoesCommonRuntime_AttributedString_Runs_Run() -> None:
            # print(f"setting up FishyJoesCommonRuntime.AttributedString.Runs.Run")
            FishyJoesCommonRuntime_AttributedString_Runs_Run_setup(
                fishyjoes_runtime.Runtime.shared.env_ref,
                _attributed_string_runs_Run_impl.ffi_new,
            )

        @fishyjoes_runtime.eval_once_now(
            'setup_FishyJoesCommonRuntime.AttributedString.CharacterView',
        )  # type: ignore[unused-ignore,no-redef]
        def setup_FishyJoesCommonRuntime_AttributedString_CharacterView() -> None:
            # print(f"setting up FishyJoesCommonRuntime.AttributedString.CharacterView")
            FishyJoesCommonRuntime_AttributedString_CharacterView_setup(
                fishyjoes_runtime.Runtime.shared.env_ref,
                _attributed_string_CharacterView_impl.ffi_new,
            )

        @fishyjoes_runtime.eval_once_now(
            'setup_FishyJoesCommonRuntime.AttributedString.Index',
        )  # type: ignore[unused-ignore,no-redef]
        def setup_FishyJoesCommonRuntime_AttributedString_Index() -> None:
            # print(f"setting up FishyJoesCommonRuntime.AttributedString.Index")
            FishyJoesCommonRuntime_AttributedString_Index_setup(
                fishyjoes_runtime.Runtime.shared.env_ref,
                _attributed_string_Index_impl.ffi_new,
            )

        @fishyjoes_runtime.eval_once_now(
            'setup_FishyJoesCommonRuntime.AttributedString.Runs',
        )  # type: ignore[unused-ignore,no-redef]
        def setup_FishyJoesCommonRuntime_AttributedString_Runs() -> None:
            # print(f"setting up FishyJoesCommonRuntime.AttributedString.Runs")
            FishyJoesCommonRuntime_AttributedString_Runs_setup(
                fishyjoes_runtime.Runtime.shared.env_ref,
                _attributed_string_Runs_impl.ffi_new,
            )

        @fishyjoes_runtime.eval_once_now(
            'setup_FishyJoesCommonRuntime.AttributedString.UnicodeScalarView',
        )  # type: ignore[unused-ignore,no-redef]
        def setup_FishyJoesCommonRuntime_AttributedString_UnicodeScalarView() -> None:
            # print(f"setting up FishyJoesCommonRuntime.AttributedString.UnicodeScalarView")
            FishyJoesCommonRuntime_AttributedString_UnicodeScalarView_setup(
                fishyjoes_runtime.Runtime.shared.env_ref,
                _attributed_string_UnicodeScalarView_impl.ffi_new,
            )

        @fishyjoes_runtime.eval_once_now('setup_FishyJoesCommonRuntime.AttributeContainer')  # type: ignore[unused-ignore,no-redef]
        def setup_FishyJoesCommonRuntime_AttributeContainer() -> None:
            # print(f"setting up FishyJoesCommonRuntime.AttributeContainer")
            FishyJoesCommonRuntime_AttributeContainer_setup(
                fishyjoes_runtime.Runtime.shared.env_ref,
                _AttributeContainer_impl.ffi_new,
            )

        @fishyjoes_runtime.eval_once_now('setup_FishyJoesCommonRuntime.AttributedString')  # type: ignore[unused-ignore,no-redef]
        def setup_FishyJoesCommonRuntime_AttributedString() -> None:
            # print(f"setting up FishyJoesCommonRuntime.AttributedString")
            FishyJoesCommonRuntime_AttributedString_setup(
                fishyjoes_runtime.Runtime.shared.env_ref,
                _AttributedString_impl.ffi_new,
            )

        @fishyjoes_runtime.eval_once_now(
            'setup_FishyJoesCommonRuntime.AttributedSubstring',
        )  # type: ignore[unused-ignore,no-redef]
        def setup_FishyJoesCommonRuntime_AttributedSubstring() -> None:
            # print(f"setting up FishyJoesCommonRuntime.AttributedSubstring")
            FishyJoesCommonRuntime_AttributedSubstring_setup(
                fishyjoes_runtime.Runtime.shared.env_ref,
                _AttributedSubstring_impl.ffi_new,
            )
