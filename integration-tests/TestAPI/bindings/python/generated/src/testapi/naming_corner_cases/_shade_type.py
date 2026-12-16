from __future__ import annotations
from . import _shade_implementation as _impl
from .. import _testapi_exported as testapi
import fishyjoes_runtime
import types
import typing

class Shade:
    """ A type to test name shadowing
    <!-- FishyJoes.export(NamingCornerCases.Shade) -->
    """

    __slots__: list[str] = [
    ]

    def __init__(
        self,
    ) -> None:
        pass

    def __repr__(self) -> str:
        return f'testapi.naming_corner_cases.Shade(...)'

    def __eq__(
        self,
        other: object,
    ) -> bool:
        if self is other: return True
        return isinstance(other, Shade) and \
            True

    def __hash__(
        self,
    ) -> int:
        return hash(())
