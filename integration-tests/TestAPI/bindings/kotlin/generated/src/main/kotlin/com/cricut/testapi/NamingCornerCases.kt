package com.cricut.testapi

import com.cricut.fishyjoes.runtime.*
import java.lang.Exception
import kotlinx.coroutines.*

/**
 * <!-- FishyJoes.export(NamingCornerCases) -->
 */
@OptIn(ExperimentalCoroutinesApi::class)
sealed class NamingCornerCases {

    companion object {
        /**
         * <!-- FishyJoes.export(class) -->
         */
        val `class`: Long
          get() = __jni_get_class()
        @JvmStatic
        @JvmName("__jni_get_class")
        private external fun __jni_get_class(): Long

        /**
         * <!-- FishyJoes.export(__dunder__) -->
         */
        val __dunder__: Long
          get() = __jni_get___dunder__()
        @JvmStatic
        @JvmName("__jni_get___dunder__")
        private external fun __jni_get___dunder__(): Long

        /**
         * <!-- FishyJoes.export(_leadingUnderscore) -->
         */
        val _leadingUnderscore: Long
          get() = __jni_get__leadingUnderscore()
        @JvmStatic
        @JvmName("__jni_get__leadingUnderscore")
        private external fun __jni_get__leadingUnderscore(): Long

        /**
         * <!-- FishyJoes.export(from) -->
         */
        fun from(
        ): kotlin.String = __jni_from()
        @JvmStatic
        @JvmName("__jni_from")
        private external fun __jni_from(
        ): kotlin.String

        /**
         * <!-- FishyJoes.export(keywordArgs) -->
         */
        fun keywordArgs(
            `class`: Long,
            list: Long
        ): Long = __jni_keywordArgs(`class`, list)
        @JvmStatic
        @JvmName("__jni_keywordArgs")
        private external fun __jni_keywordArgs(
            `class`: Long,
            list: Long
        ): Long

        init { loadNativeLibs() }
    }

    /**
     * A type to test name shadowing
     * <!-- FishyJoes.export(NamingCornerCases.Shade) -->
     */
    class Shade(
    ) {
        override fun equals(
            other: Any?
        ): kotlin.Boolean = other is NamingCornerCases.Shade

        override fun hashCode(
        ): kotlin.Int = (NamingCornerCases.Shade::class.java.name).hashCode()

        override fun toString(
        ): kotlin.String = "NamingCornerCases.Shade()"

        fun copy(
        ) = NamingCornerCases.Shade()

        companion object {
            init { loadNativeLibs() }
        }
    }

    /**
     * <!-- FishyJoes.export(NamingCornerCases.ShadowBox) -->
     */
    @OptIn(ExperimentalCoroutinesApi::class)
    sealed class ShadowBox {
        data class Shade(
            var shadeValue: com.cricut.testapi.NamingCornerCases.Shade
        ) : ShadowBox()

        companion object {
            init { loadNativeLibs() }
        }
    }
}
