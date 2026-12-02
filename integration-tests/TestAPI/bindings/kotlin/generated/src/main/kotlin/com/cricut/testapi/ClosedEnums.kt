package com.cricut.testapi

import com.cricut.fishyjoes.runtime.*
import java.lang.Exception
import kotlinx.coroutines.*

/**
 * <!-- FishyJoes.export(ClosedEnums) -->
 */
@OptIn(ExperimentalCoroutinesApi::class)
sealed class ClosedEnums {

    companion object {
        /**
         * <!-- FishyJoes.export(takeSync) -->
         */
        fun takeSync(
            mode: com.cricut.testapi.ClosedMode
        ): kotlin.String = __jni_takeSync(mode)
        @JvmStatic
        @JvmName("__jni_takeSync")
        private external fun __jni_takeSync(
            mode: com.cricut.testapi.ClosedMode
        ): kotlin.String

        /**
         * <!-- FishyJoes.export(takeHolder) -->
         */
        fun takeHolder(
            holder: com.cricut.testapi.ClosedModeHolder
        ): kotlin.String = __jni_takeHolder(holder)
        @JvmStatic
        @JvmName("__jni_takeHolder")
        private external fun __jni_takeHolder(
            holder: com.cricut.testapi.ClosedModeHolder
        ): kotlin.String

        /**
         * <!-- FishyJoes.export(takeAsync) -->
         */
        suspend fun takeAsync(
            mode: com.cricut.testapi.ClosedMode
        ): kotlin.String = __jni_takeAsync(mode).await()
        @JvmStatic
        @JvmName("__jni_takeAsync")
        private external fun __jni_takeAsync(
            mode: com.cricut.testapi.ClosedMode
        ): kotlinx.coroutines.Deferred<kotlin.String>

        /**
         * The host closure returns the enum, so a host value crosses into Swift on the way out of the closure.
         * <!-- FishyJoes.export(callClosure) -->
         */
        suspend fun callClosure(
            closure: (suspend () -> com.cricut.testapi.ClosedMode)
        ): kotlin.String = __jni_callClosure(closure).await()
        @JvmStatic
        @JvmName("__jni_callClosure")
        private external fun __jni_callClosure(
            closure: (suspend () -> com.cricut.testapi.ClosedMode)
        ): kotlinx.coroutines.Deferred<kotlin.String>

        init { loadNativeLibs() }
    }
}
