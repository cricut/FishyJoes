package com.cricut.testapi

import com.cricut.fishyjoes.runtime.*
import java.lang.Exception
import kotlinx.coroutines.*

/**
 * <!-- FishyJoes.export(ClosedModeHolder) -->
 */
data class ClosedModeHolder(
    var mode: com.cricut.testapi.ClosedMode
) {

    companion object {
        init { loadNativeLibs() }
    }
}
