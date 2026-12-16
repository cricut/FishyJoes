from __future__ import annotations
from .. import _python_naming_collisions_implementation as _impl
from .. import _testapi_exported as testapi
import fishyjoes_runtime
import types
import typing

__all__: list[str] = [
    "from_",
    "get_class_",
    "get_dunder____",
    "get_is_na_n",
    "get_leading_underscore_",
    "get_list",
    "get_title_url",
    "get_url",
    "keyword_args",
]

def get_class_() -> int:
    """<!-- FishyJoes.export(class) -->"""
    return _impl.iota_get_TestAPI_PythonNamingCollisions_class(fishyjoes_runtime.Runtime.shared.env_ref)

def get_dunder____() -> int:
    """<!-- FishyJoes.export(__dunder__) -->"""
    return _impl.iota_get_TestAPI_PythonNamingCollisions___dunder__(fishyjoes_runtime.Runtime.shared.env_ref)

def get_is_na_n() -> bool:
    """<!-- FishyJoes.export(isNaN) -->"""
    return _impl.iota_get_TestAPI_PythonNamingCollisions_isNaN(fishyjoes_runtime.Runtime.shared.env_ref)

def get_leading_underscore_() -> int:
    """<!-- FishyJoes.export(_leadingUnderscore) -->"""
    return _impl.iota_get_TestAPI_PythonNamingCollisions__leadingUnderscore(fishyjoes_runtime.Runtime.shared.env_ref)

def get_list() -> int:
    """<!-- FishyJoes.export(list) -->"""
    return _impl.iota_get_TestAPI_PythonNamingCollisions_list(fishyjoes_runtime.Runtime.shared.env_ref)

def get_title_url() -> str:
    """ `URL` and `Url` both snake-case to `url`; sibling collisions are a
    generation error, resolved with an explicit verbatim `python:` name.
    <!-- FishyJoes.export(Url, python: title_url) -->
    """
    return fishyjoes_runtime.consume_created_ref(_impl.iota_get_TestAPI_PythonNamingCollisions_Url(fishyjoes_runtime.Runtime.shared.env_ref), str)

def get_url() -> str:
    """<!-- FishyJoes.export(URL) -->"""
    return fishyjoes_runtime.consume_created_ref(_impl.iota_get_TestAPI_PythonNamingCollisions_URL(fishyjoes_runtime.Runtime.shared.env_ref), str)

def from_(
) -> str:
    """<!-- FishyJoes.export(from) -->"""
    return fishyjoes_runtime.consume_created_ref(
        _impl.iota_TestAPI_PythonNamingCollisions_from(
            fishyjoes_runtime.Runtime.shared.env_ref,
        ),
        str
    )

def keyword_args(
    class_: int,
    list_: int,
) -> int:
    """<!-- FishyJoes.export(keywordArgs) -->"""
    return _impl.iota_TestAPI_PythonNamingCollisions_keywordArgs(
        fishyjoes_runtime.Runtime.shared.env_ref,
        class_,
        list_,
    )
