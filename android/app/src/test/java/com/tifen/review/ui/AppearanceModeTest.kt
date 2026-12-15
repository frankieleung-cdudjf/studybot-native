package com.tifen.review.ui

import com.tifen.review.ui.theme.AppearanceMode
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** 外观三档：默认跟随系统、浅/深固定、未知存储值回落跟随系统（不破坏旧数据）。 */
class AppearanceModeTest {
    @Test
    fun systemFollowsSystemDark() {
        assertTrue(AppearanceMode.SYSTEM.resolveDark(systemDark = true))
        assertFalse(AppearanceMode.SYSTEM.resolveDark(systemDark = false))
    }

    @Test
    fun lightAndDarkAreFixed() {
        assertFalse(AppearanceMode.LIGHT.resolveDark(systemDark = true))
        assertFalse(AppearanceMode.LIGHT.resolveDark(systemDark = false))
        assertTrue(AppearanceMode.DARK.resolveDark(systemDark = true))
        assertTrue(AppearanceMode.DARK.resolveDark(systemDark = false))
    }

    @Test
    fun storageRoundTripAndFallback() {
        for (mode in AppearanceMode.entries) {
            assertEquals(mode, AppearanceMode.fromStorage(mode.storageValue))
        }
        assertEquals(AppearanceMode.SYSTEM, AppearanceMode.fromStorage(null))
        assertEquals(AppearanceMode.SYSTEM, AppearanceMode.fromStorage(""))
        assertEquals(AppearanceMode.SYSTEM, AppearanceMode.fromStorage("unknown"))
    }
}
