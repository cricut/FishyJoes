from __future__ import annotations

import importlib.resources
import os
import shutil
import sys
import tempfile
from importlib.resources.abc import Traversable
from pathlib import Path
from typing import Any, Callable, cast

from _cffi_backend import Lib
from cffi import FFI


# Contains the raw C ABI function bindings for the FishyJoes runtime, bound to the dynamic library.

def platform_dylib_ext() -> str:
    if sys.platform == "darwin":
        return "dylib"
    elif sys.platform == "win32":
        return "dll"
    else:
        return "so"

def platform_shared_lib_name(library: str) -> str:
    prefix = "" if sys.platform == "win32" else "lib"
    return f"{prefix}{library}.{platform_dylib_ext()}"

ffi = FFI()

class LibraryLoader:
    """ Utility class to copy shared libraries to a common folder on platforms that need it (currently linux)
    """
    temp_directory: tempfile.TemporaryDirectory[str] | None = None
    _loaded_libraries: dict[str, Lib] = {}

    def __init__(self, copy_to_temp_directory: bool):
        if copy_to_temp_directory:
            self.temp_directory = tempfile.TemporaryDirectory(prefix="fishyjoes_libs_")

    def prepare_libs(self, resource_directory: Traversable) -> None:
        if self.temp_directory is None:
            # No copy needed on this platform
            return
        for resource in resource_directory.joinpath('native').iterdir():
            if resource.is_file() and str(resource).endswith('.' + platform_dylib_ext()):
                with importlib.resources.as_file(resource) as source_lib_path:
                    basename = source_lib_path.parts[-1]
                    dest_lib_path = f"{self.temp_directory.name}/{basename}"
                    print(f"copy {source_lib_path} to {dest_lib_path}")
                    shutil.copyfile(str(source_lib_path), dest_lib_path)

    def load_lib(self, package_name: importlib.resources.Anchor, lib_name: str) -> Lib:
        lib = self._loaded_libraries.get(lib_name)
        if lib is not None:
            return lib

        resource_directory = importlib.resources.files(package_name)
        ffi.cdef((resource_directory / '_declarations.h').read_text("utf-8"))
        self.prepare_libs(resource_directory)

        if self.temp_directory is None:
            load_dir = str(resource_directory.joinpath('native'))
        else:
            load_dir = self.temp_directory.name
        load_path = f"{load_dir}/{platform_shared_lib_name(lib_name)}"
        if hasattr(os, 'add_dll_directory'):
            with os.add_dll_directory(load_dir):
                lib = ffi.dlopen(load_path, getattr(ffi, 'RTLD_LAZY', 0))
        else:
            lib = ffi.dlopen(load_path, getattr(ffi, 'RTLD_LAZY', 0))
        self._loaded_libraries[lib_name] = lib
        return lib

_library_loader = LibraryLoader(copy_to_temp_directory=(sys.platform == "linux"))

def load_library(package_name: importlib.resources.Anchor, iota_library: str) -> Lib:
    return _library_loader.load_lib(package_name, iota_library)

_fishyjoes_runtime_lib = load_library('fishyjoes_runtime', 'FishyJoesIotaRuntime')

# MARK: utilities

def callback[F: Callable[..., Any]](cdecl: str | FFI.CType) -> Callable[[F], F]:
    """Like ffi.callback, but with stricter a type annotation"""
    try:
        # HACK: The CFFI C parser is incredibly slow to spin up, and can take minutes to parse all the single-identifier typedefs we need.
        # Try to pull the internal already-parsed typedef directly from its cache to speed up import.
        with ffi._lock: # type: ignore
            cdecl = ffi._get_cached_btype(ffi._parser._declarations[f'typedef {cdecl}'][0]) # type: ignore
    except KeyError:
        pass
    return cast(Callable[[F], F], ffi.callback(cdecl))

def lazy_once(tag: str) -> Callable[[Callable[[], None]], Callable[[], None]]:
    return lambda fn: lambda: ffi.init_once(fn, tag)

def eval_once_now(tag: str) -> Callable[[Callable[[], None]], None]:
    """Evaluate the function immediately, as long as the tag hasn't been seen before"""
    def outer(fn: Callable[[], None]) -> None:
        ffi.init_once(fn, tag)
    return outer

__all__ = ['ffi', 'callback', 'lazy_once', 'eval_once_now', '_fishyjoes_runtime_lib', 'load_library']
