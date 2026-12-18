from __future__ import annotations
from . import _shadow_box_implementation as _impl
from . import shadow_box
from .. import _testapi_exported as testapi
import fishyjoes_runtime
import types
import typing

class _BaseShadowBox:
    """<!-- FishyJoes.export(NamingCornerCases.ShadowBox) -->"""

# String type syntax used to avoid circular import problems at runtime
ShadowBox: typing.TypeAlias = typing.Union[
    'shadow_box.Shade',
]
