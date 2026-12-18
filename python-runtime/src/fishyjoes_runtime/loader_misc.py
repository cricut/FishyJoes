from __future__ import annotations

from typing import NewType
from typing import Callable, TypeAlias

from fishyjoes_runtime._fishyjoesruntime_c_api import _fishyjoes_runtime_lib, callback, ffi
from fishyjoes_runtime.ffi_types import *
from fishyjoes_runtime.runtime import Runtime, consume_ref, create_ref, peek_ref, catch_by_out_ref

URI = NewType("URI", str)

# MARK: C APIs

_StringLengthFn: TypeAlias = Callable[[UnownedRef, OutCreatedRef], int]
_StringCodeUnitsFn: TypeAlias = Callable[[UnownedRef, Pointer, OutCreatedRef], None]
_StringConstructorFn: TypeAlias = Callable[[Pointer, int, OutCreatedRef], CreatedRef]

_DataLengthFn: TypeAlias = Callable[[UnownedRef, OutCreatedRef], int]
_DataBytesFn: TypeAlias = Callable[[UnownedRef, Pointer, OutCreatedRef], None]
_DataConstructorFn: TypeAlias = Callable[[Pointer, int, OutCreatedRef], CreatedRef]

_URLAbsoluteURIFn: TypeAlias = Callable[[UnownedRef, OutCreatedRef], CreatedRef]
_URLConstructorFn: TypeAlias = Callable[[ConsumedRef, OutCreatedRef], CreatedRef]

_Swift_String_setup: \
    Callable[[EnvRef, _StringLengthFn, _StringCodeUnitsFn, _StringConstructorFn], None] = \
    getattr(_fishyjoes_runtime_lib, "Swift_String_setup")

_FishyJoesCommonRuntime_Data_setup: \
    Callable[[EnvRef, _DataLengthFn, _DataBytesFn, _DataConstructorFn], None] = \
    getattr(_fishyjoes_runtime_lib, "FishyJoesCommonRuntime_Data_setup")

_FishyJoesCommonRuntime_URL_setup: \
    Callable[[EnvRef, _URLAbsoluteURIFn, _URLConstructorFn], None] = \
    getattr(_fishyjoes_runtime_lib, "FishyJoesCommonRuntime_URL_setup")


# MARK: C callback implementations

@callback("FishyJoes_StringLengthFn")
@catch_by_out_ref(default=0)
def _string_length(string_ref: UnownedRef) -> int:
    string = peek_ref(string_ref, str)
    string_bytes = string.encode("utf-16-le")
    return len(string_bytes) // 2


@callback("FishyJoes_StringCodeUnitsFn")
@catch_by_out_ref(default=None)
def _string_code_units(string_ref: UnownedRef, out_code_units: Pointer) -> None:
    string = peek_ref(string_ref, str)
    string_bytes = string.encode("utf-16-le")
    ffi.memmove(out_code_units, string_bytes, len(string_bytes))


@callback("FishyJoes_StringConstructorFn")
@catch_by_out_ref(default=CreatedRef(ffi.NULL))
def _string_constructor(code_units: Pointer, code_unit_count: int) -> CreatedRef:
    string = ffi.unpack(code_units, code_unit_count // 2)
    return create_ref(string)


@callback("FishyJoes_DataLengthFn")
@catch_by_out_ref(default=0)
def _data_length(bytes_ref: UnownedRef) -> int:
    return len(peek_ref(bytes_ref, bytes))


@callback("FishyJoes_DataBytesFn")
@catch_by_out_ref(default=None)
def _data_bytes(bytes_ref: UnownedRef, out_bytes: Pointer) -> None:
    data = peek_ref(bytes_ref, bytes)
    ffi.memmove(out_bytes, data, len(data))


@callback("FishyJoes_DataConstructorFn")
@catch_by_out_ref(default=CreatedRef(ffi.NULL))
def _data_constructor(contents: Pointer, length: int) -> CreatedRef:
    data = bytes(ffi.buffer(contents, length))
    return create_ref(data)


@callback("FishyJoes_URLAbsoluteURIFn")
@catch_by_out_ref(default=CreatedRef(ffi.NULL))
def _url_absolute_uri(url_ref: UnownedRef) -> CreatedRef:
    url = peek_ref(url_ref, str)
    return create_ref(url)


@callback("FishyJoes_URLConstructorFn")
@catch_by_out_ref(default=CreatedRef(ffi.NULL))
def _url_constructor(url_string_ref: ConsumedRef) -> CreatedRef:
    url_string = consume_ref(url_string_ref, str)
    return create_ref(url_string)

# MARK: setup

def setup_misc() -> None:
    _Swift_String_setup(
        Runtime.shared.env_ref,
        _string_length,
        _string_code_units,
        _string_constructor,
    )
    _FishyJoesCommonRuntime_Data_setup(
        Runtime.shared.env_ref,
        _data_length,
        _data_bytes,
        _data_constructor
    )
    _FishyJoesCommonRuntime_URL_setup(
        Runtime.shared.env_ref,
        _url_absolute_uri,
        _url_constructor
    )
