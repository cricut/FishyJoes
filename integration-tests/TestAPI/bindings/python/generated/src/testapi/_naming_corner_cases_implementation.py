from __future__ import annotations
from . import _testapi_exported as testapi
from . import naming_corner_cases
from ._c_api import _testapi_lib
import fishyjoes_runtime
import types
import typing

# MARK: C APIs

iota_get_TestAPI_NamingCornerCases_class: typing.Callable[[
    fishyjoes_runtime.EnvRef,
], int] = \
    fishyjoes_runtime.raise_by_out_ref(getattr(_testapi_lib, '__iota_get_TestAPI_NamingCornerCases_class'))

iota_get_TestAPI_NamingCornerCases___dunder__: typing.Callable[[
    fishyjoes_runtime.EnvRef,
], int] = \
    fishyjoes_runtime.raise_by_out_ref(getattr(_testapi_lib, '__iota_get_TestAPI_NamingCornerCases___dunder__'))

iota_get_TestAPI_NamingCornerCases__leadingUnderscore: typing.Callable[[
    fishyjoes_runtime.EnvRef,
], int] = \
    fishyjoes_runtime.raise_by_out_ref(getattr(_testapi_lib, '__iota_get_TestAPI_NamingCornerCases__leadingUnderscore'))

iota_TestAPI_NamingCornerCases_from: typing.Callable[[
    fishyjoes_runtime.EnvRef,
], fishyjoes_runtime.CreatedRef] = \
    fishyjoes_runtime.raise_by_out_ref(getattr(_testapi_lib, '__iota_TestAPI_NamingCornerCases_from'))

iota_TestAPI_NamingCornerCases_keywordArgs: typing.Callable[[
    fishyjoes_runtime.EnvRef,
    int,
    int,
], int] = \
    fishyjoes_runtime.raise_by_out_ref(getattr(_testapi_lib, '__iota_TestAPI_NamingCornerCases_keywordArgs'))

# MARK: C callback implementations

# MARK: setup
