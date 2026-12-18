from __future__ import annotations
from . import shadow_box
from .. import _naming_corner_cases_implementation as _impl
from .. import _testapi_exported as testapi
from ._shade_type import Shade
from ._shadow_box_type import ShadowBox
import fishyjoes_runtime
import types
import typing

__all__: list[str] = [
    "Shade",
    "ShadowBox",
    "from_",
    "get_class_",
    "get_dunder____",
    "get_leading_underscore_",
    "keyword_args",
    "shadow_box",
]

def get_class_() -> int:
    """<!-- FishyJoes.export(class) -->"""
    return _impl.iota_get_TestAPI_NamingCornerCases_class(fishyjoes_runtime.Runtime.shared.env_ref)

def get_dunder____() -> int:
    """<!-- FishyJoes.export(__dunder__) -->"""
    return _impl.iota_get_TestAPI_NamingCornerCases___dunder__(fishyjoes_runtime.Runtime.shared.env_ref)

def get_leading_underscore_() -> int:
    """<!-- FishyJoes.export(_leadingUnderscore) -->"""
    return _impl.iota_get_TestAPI_NamingCornerCases__leadingUnderscore(fishyjoes_runtime.Runtime.shared.env_ref)

def from_(
) -> str:
    """<!-- FishyJoes.export(from) -->"""
    return fishyjoes_runtime.consume_created_ref(
        _impl.iota_TestAPI_NamingCornerCases_from(
            fishyjoes_runtime.Runtime.shared.env_ref,
        ),
        str
    )

def keyword_args(
    class_: int,
    list_: int,
) -> int:
    """<!-- FishyJoes.export(keywordArgs) -->"""
    return _impl.iota_TestAPI_NamingCornerCases_keywordArgs(
        fishyjoes_runtime.Runtime.shared.env_ref,
        class_,
        list_,
    )
