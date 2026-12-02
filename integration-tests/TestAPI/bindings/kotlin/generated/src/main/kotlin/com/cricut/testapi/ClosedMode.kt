package com.cricut.testapi

import com.cricut.fishyjoes.runtime.*
import java.lang.Exception
import kotlinx.coroutines.*

/**
 * A closed enum with no payload. The host sends it into Swift; Swift never sees a case it does not know.
 * <!-- FishyJoes.export(ClosedMode) -->
 */
@OptIn(ExperimentalCoroutinesApi::class)
sealed class ClosedMode {
    object A : ClosedMode()
    object B : ClosedMode()

    companion object {
        init { loadNativeLibs() }
    }
}
