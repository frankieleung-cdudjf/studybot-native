package com.tifen.review.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val LightColors = lightColorScheme(
    primary = Color(0xFF2F6FED),
    onPrimary = Color.White,
    primaryContainer = Color(0xFFDCE8FF),
    secondary = Color(0xFF5B8DEF),
    surface = Color(0xFFF7F8FA),
    surfaceVariant = Color(0xFFE8ECF3),
    onSurface = Color(0xFF1A2333),
    onSurfaceVariant = Color(0xFF5A6474)
)

private val DarkColors = darkColorScheme(
    primary = Color(0xFF7AA7FF),
    onPrimary = Color(0xFF0B1B3A),
    primaryContainer = Color(0xFF1E3A6E),
    secondary = Color(0xFF7AA7FF),
    surface = Color(0xFF12151C),
    surfaceVariant = Color(0xFF232833),
    onSurface = Color(0xFFE8ECF3),
    onSurfaceVariant = Color(0xFFA7B0C0)
)

@Composable
fun StudyBotTheme(darkTheme: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = if (darkTheme) DarkColors else LightColors,
        content = content
    )
}
