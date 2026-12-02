package com.cricut.testapi

import kotlinx.coroutines.runBlocking
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test

internal class ClosedEnumsTests {
    // ClosedMode is a sealed class, so Kotlin code cannot build a case the library does not know.
    @Test
    fun testValidValues() = runBlocking {
        assertEquals("a", ClosedEnums.takeSync(ClosedMode.A))
        assertEquals("b", ClosedEnums.takeHolder(ClosedModeHolder(ClosedMode.B)))
        assertEquals("a", ClosedEnums.takeAsync(ClosedMode.A))
        assertEquals("got b", ClosedEnums.callClosure { ClosedMode.B })
    }
}
