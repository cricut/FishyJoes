from __future__ import annotations
from . import shadow_box
from .. import _testapi_exported as testapi
from .._c_api import _testapi_lib
from ._shadow_box_type import _BaseShadowBox
import fishyjoes_runtime
import types
import typing

# MARK: C APIs

# MARK: C callback implementations

@fishyjoes_runtime.callback("TestAPI_NamingCornerCases_ShadowBox_DiscriminatorFn")
@fishyjoes_runtime.catch_by_out_ref(default=0)
def enum_discriminator(obj_ref: fishyjoes_runtime.UnownedRef) -> int:
    match fishyjoes_runtime.peek_ref(obj_ref, _BaseShadowBox):
        case shadow_box.Shade(): return 0
        case unknown: raise ValueError(f'Unknown ShadowBox case "{unknown}". Enums are not meant to be extended.')

@fishyjoes_runtime.callback("TestAPI_NamingCornerCases_ShadowBox_ShadeConstructorFn")
@fishyjoes_runtime.catch_by_out_ref(default=fishyjoes_runtime.CREATED_REF_NULL)
def new_shade(
    shade_value: fishyjoes_runtime.ConsumedRef,
) -> fishyjoes_runtime.CreatedRef:
    return fishyjoes_runtime.create_ref(shadow_box.Shade(
        fishyjoes_runtime.consume_ref(shade_value, testapi.naming_corner_cases.Shade),
    ))

@fishyjoes_runtime.callback("TestAPI_NamingCornerCases_ShadowBox_ShadeExtractorFn")
@fishyjoes_runtime.catch_by_out_ref(default=None)
def extract_shade(
    obj: fishyjoes_runtime.UnownedRef,
    out_shade_value: fishyjoes_runtime.OutCreatedRef,
) -> None:
    self = fishyjoes_runtime.peek_ref(obj, shadow_box.Shade)
    out_shade_value[0] = fishyjoes_runtime.create_ref(self.shadeValue)

# MARK: setup
