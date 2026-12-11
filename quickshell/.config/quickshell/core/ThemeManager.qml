pragma Singleton
import QtQuick

QtObject {
    id: root

    signal themeUpdated()

    property color background: "#111318"
    property color inkBg: "#e2e2e9"
    property color surface: "#111318"
    property color inkSurf: "#e2e2e9"
    property color surfaceVariant: "#44474f"
    property color inkSurfVar: "#c4c6d0"

    // Material 3 tonal surfaces (from matugen).
    property color surfaceDim: "#0e1415"
    property color surfaceBright: "#343a3b"
    property color surfaceContainerLowest: "#090f10"
    property color surfaceContainerLow: "#161d1d"
    property color surfaceContainer: "#1a2121"
    property color surfaceContainerHigh: "#252b2c"
    property color surfaceContainerHighest: "#303637"
    property color surfaceTint: "#81d3dd"

    property color primary: "#adc6ff"
    property color inkPrim: "#112f60"
    property color primaryContainer: "#2b4678"
    property color inkPrimCont: "#d8e2ff"

    property color secondary: "#bfc6dc"
    property color inkSec: "#293041"
    property color secondaryContainer: "#3f4759"
    property color inkSecCont: "#dbe2f9"

    property color tertiary: "#debcdf"
    property color inkTer: "#402843"
    property color tertiaryContainer: "#583e5b"
    property color inkTerCont: "#fcd7fb"

    property color err: "#ffb4ab"
    property color inkErr: "#690005"
    property color errContainer: "#93000a"
    property color inkErrCont: "#ffdad6"

    property color outline: "#8e9099"
    property color outlineVariant: "#44474f"
    property color colorShadow: "#000000"
    property color scrim: "#000000"
    property color inverseSurface: "#dee4e4"
    property color inverseOnSurface: "#2b3132"
    property color inversePrimary: "#006971"

    property color inkBgMuted: "#9a9ca6"

    // Global UI style. true = glass; false = flat Material tonal surfaces.
    property bool glassMode: true
    // Accent used by the Settings tab; changed with the selected category.
    property color settingsAccent: primary

    // ─── MODE-AWARE DERIVED COLORS ───
    // True for light palettes. Derived from the background lightness so it also
    // covers matugen's "smart" mode.
    readonly property bool isLight: background.hslLightness > 0.5

    // Bottom edge of the bar, concave panels and toasts. Dark keeps the original
    // darkening (background * 0.6); light stays flat so surfaces don't turn into
    // a muddy gray and the bar has no gradient.
    readonly property color panelShade: !glassMode
        ? surfaceContainer
        : (isLight
            ? Qt.rgba(background.r, background.g, background.b, 1)
            : Qt.rgba(background.r * 0.6, background.g * 0.6, background.b * 0.6, 1))

    // ─── SOFT (PASTEL) ACCENT TEXT ───
    // In light mode accents are blended toward the light background so text and
    // icons stay pastel and cohesive. Dark returns the original colors unchanged.
    readonly property real pastelMix: 0.25

    function pastel(c, t) {
        return Qt.rgba(c.r * (1 - t) + background.r * t,
                       c.g * (1 - t) + background.g * t,
                       c.b * (1 - t) + background.b * t,
                       1)
    }

    readonly property color softPrimary: isLight ? pastel(primary, pastelMix) : primary
    readonly property color softSecondary: isLight ? pastel(secondary, pastelMix) : secondary
    readonly property color softTertiary: isLight ? pastel(tertiary, pastelMix) : tertiary
    readonly property color softError: isLight ? pastel(err, pastelMix) : err

    // "on container" text colors (used by bar pills). Dark keeps the exact roles;
    // light maps them to the matching pastel hue instead of near-black.
    readonly property color softOnPrimary: isLight ? pastel(primary, pastelMix) : inkPrimCont
    readonly property color softOnSecondary: isLight ? pastel(secondary, pastelMix) : inkSecCont
    readonly property color softOnTertiary: isLight ? pastel(tertiary, pastelMix) : inkTerCont

    // Aliases for semantic color names used across modules
    readonly property alias onBackground: root.inkBg
    readonly property alias onPrimary: root.inkPrim
    readonly property alias onPrimaryContainer: root.inkPrimCont
    readonly property alias error: root.err
    readonly property alias onBackgroundMuted: root.inkBgMuted

    function alpha(baseColor, opacity) {
        return Qt.rgba(baseColor.r, baseColor.g, baseColor.b, opacity)
    }

    // ─── GLASS RECIPE ───
    // Superficies translúcidas con separación suficiente del panel y estados
    // activos con borde de acento, sin volver a tarjetas opacas.
    readonly property color glassCardFill: alpha(inkSurf, isLight ? 0.055 : 0.08)
    readonly property color glassControlFill: alpha(inkSurf, isLight ? 0.05 : 0.07)
    readonly property color glassBorder: alpha(outline, isLight ? 0.30 : 0.32)
    readonly property color glassControlBorder: alpha(outline, isLight ? 0.26 : 0.28)
    readonly property color glassHover: alpha(inkSurf, isLight ? 0.09 : 0.10)
    readonly property real glassHighlight: isLight ? 0.05 : 0.08

    // ─── RAW GLASS PRIMITIVES ───
    // Used only by components that must keep the glass look in every theme
    // (NowPlayingCard and the OSD slider).
    function glassActiveFill(accent) {
        return alpha(accent, isLight ? 0.15 : 0.17)
    }

    function glassActiveBorder(accent) {
        return alpha(accent, isLight ? 0.40 : 0.42)
    }

    function mix(baseColor, tintColor, amount) {
        return Qt.rgba(
            baseColor.r * (1 - amount) + tintColor.r * amount,
            baseColor.g * (1 - amount) + tintColor.g * amount,
            baseColor.b * (1 - amount) + tintColor.b * amount,
            1)
    }

    function sameColor(a, b) {
        return Math.abs(a.r - b.r) < 0.02
            && Math.abs(a.g - b.g) < 0.02
            && Math.abs(a.b - b.b) < 0.02
    }

    // Maps an area accent to its Material container role.
    function containerFor(accent) {
        if (sameColor(accent, primary)) return primaryContainer
        if (sameColor(accent, secondary)) return secondaryContainer
        if (sameColor(accent, tertiary)) return tertiaryContainer
        if (sameColor(accent, err)) return errContainer
        return secondaryContainer
    }

    // Material 3 state layers. `*On` variants return an opaque blend for
    // controls whose background is a single solid color.
    function hoverLayer() { return alpha(inkSurf, 0.08) }
    function pressedLayer() { return alpha(inkSurf, 0.12) }
    function hoverOn(baseColor) { return mix(baseColor, inkSurf, 0.08) }
    function pressedOn(baseColor) { return mix(baseColor, inkSurf, 0.12) }

    function glassFillFor(accent) {
        return isLight
            ? alpha(mix(inkSurf, accent, 0.45), 0.055)
            : alpha(mix(surfaceVariant, accent, 0.70), 0.11)
    }

    function glassControlFillFor(accent) {
        return isLight
            ? alpha(mix(inkSurf, accent, 0.40), 0.05)
            : alpha(mix(surfaceVariant, accent, 0.65), 0.08)
    }

    function glassBorderFor(accent) {
        return isLight
            ? alpha(mix(outline, accent, 0.55), 0.30)
            : alpha(mix(outline, accent, 0.78), 0.26)
    }

    function glassControlBorderFor(accent) {
        return isLight
            ? alpha(mix(outline, accent, 0.50), 0.26)
            : alpha(mix(outline, accent, 0.72), 0.23)
    }

    function glassHoverFor(accent) {
        return isLight
            ? alpha(mix(inkSurf, accent, 0.45), 0.09)
            : alpha(mix(surfaceVariant, accent, 0.72), 0.13)
    }

    // ─── THEME-AWARE SURFACES ───
    // Glass: translucent tints + visible borders (via surfaceBorderWidth).
    // Material: opaque, subtle tonal fills and no borders.
    readonly property int surfaceBorderWidth: glassMode ? 1 : 0
    readonly property int dropdownBorderWidth: 1
    // Card containers get a visible border in Material; pills keep their own
    // border handling and are not affected by this width.
    readonly property int containerBorderWidth: 1

    function materialContainerBorder() {
        return outlineVariant
    }

    // Subtle area identity over the tonal roles. Dark uses slightly more
    // saturation; light stays closer to the surface.
    function materialTintCard(accent) {
        return mix(surfaceContainerHigh, accent, isLight ? 0.035 : 0.06)
    }

    function materialTintControl(accent) {
        return mix(surfaceContainerHighest, accent, isLight ? 0.045 : 0.08)
    }

    function materialTintSubcard(accent) {
        return mix(surfaceContainerHighest, accent, isLight ? 0.040 : 0.07)
    }

    function materialTintPanel(accent) {
        return mix(surfaceContainer, accent, isLight ? 0.025 : 0.04)
    }

    function surfaceContainerBorderFor(accent) {
        return glassMode ? surfaceBorderFor(accent) : materialContainerBorder()
    }

    function surfaceContainerBorderPanel(accent) {
        return glassMode ? surfaceBorderPanel(accent) : materialContainerBorder()
    }

    function surfaceContainerBorderTask(accent) {
        return glassMode ? surfaceBorderTask(accent) : materialContainerBorder()
    }

    function surfaceContainerBorderAssistant(accent) {
        return glassMode ? surfaceBorderAssistant(accent) : materialContainerBorder()
    }

    function surfaceContainerBorderLauncher(accent) {
        return glassMode ? surfaceBorderLauncher(accent) : materialContainerBorder()
    }

    function surfaceContainerBorderError() {
        return glassMode ? alpha(err, 0.40) : alpha(err, 0.40)
    }

    function surfaceFillFor(accent) {
        if (glassMode) return glassFillFor(accent)
        return materialTintCard(accent)
    }

    function surfaceControlFillFor(accent) {
        if (glassMode) return glassControlFillFor(accent)
        return materialTintControl(accent)
    }

    function surfaceBorderFor(accent) {
        if (glassMode) return glassBorderFor(accent)
        return outlineVariant
    }

    function surfaceControlBorderFor(accent) {
        if (glassMode) return glassControlBorderFor(accent)
        return outlineVariant
    }

    function surfaceHoverFor(accent) {
        if (glassMode) return hoverLayer()
        return hoverOn(surfaceContainerHighest)
    }

    function surfaceControlFillNeutral() {
        if (glassMode) return glassControlFill
        return surfaceContainer
    }

    function surfaceControlBorderNeutral() {
        if (glassMode) return glassControlBorder
        return outlineVariant
    }

    function surfaceNeutralFill() {
        if (glassMode) return alpha(inkSurf, isLight ? 0.05 : 0.06)
        return surfaceContainerHighest
    }

    function surfaceNeutralBorder() {
        if (glassMode) return alpha(inkSurf, isLight ? 0.06 : 0.08)
        return outlineVariant
    }

    function surfaceActiveFill(accent) {
        if (glassMode) return glassActiveFill(accent)
        return containerFor(accent)
    }

    function surfaceActiveBorder(accent) {
        if (glassMode) return glassActiveBorder(accent)
        return outlineVariant
    }

    // ─── MAIN CARD LEVEL (Home / Date / Settings) ───
    function surfaceFillPanel(accent) {
        if (!glassMode)
            return materialTintCard(accent)
        return isLight
            ? alpha(mix(inkSurf, accent, 0.45), 0.065)
            : alpha(mix(surfaceVariant, accent, 0.70), 0.15)
    }

    function surfaceBorderPanel(accent) {
        if (!glassMode) return outlineVariant
        return isLight
            ? alpha(mix(outline, accent, 0.55), 0.34)
            : alpha(mix(outline, accent, 0.78), 0.30)
    }

    function surfaceHoverPanel(accent) {
        if (glassMode) return hoverLayer()
        return hoverOn(surfaceContainerHigh)
    }

    // ─── ASSISTANT LEVEL ───
    function surfaceFillAssistant(accent) {
        if (!glassMode)
            return materialTintCard(accent)
        return isLight
            ? alpha(mix(inkSurf, accent, 0.45), 0.075)
            : alpha(mix(surfaceVariant, accent, 0.70), 0.20)
    }

    function surfaceControlFillAssistant(accent) {
        if (!glassMode)
            return materialTintControl(accent)
        return isLight
            ? alpha(mix(inkSurf, accent, 0.40), 0.068)
            : alpha(mix(surfaceVariant, accent, 0.65), 0.16)
    }

    function surfaceBorderAssistant(accent) {
        if (!glassMode) return outlineVariant
        return isLight
            ? alpha(mix(outline, accent, 0.55), 0.36)
            : alpha(mix(outline, accent, 0.78), 0.38)
    }

    function surfaceControlBorderAssistant(accent) {
        if (!glassMode) return outlineVariant
        return isLight
            ? alpha(mix(outline, accent, 0.50), 0.32)
            : alpha(mix(outline, accent, 0.72), 0.34)
    }

    function surfaceHoverAssistant(accent) {
        if (glassMode) return hoverLayer()
        return hoverOn(surfaceContainerHighest)
    }

    function surfaceActiveFillAssistant(accent) {
        if (glassMode) return alpha(accent, isLight ? 0.20 : 0.23)
        return containerFor(accent)
    }

    function surfaceActiveBorderAssistant(accent) {
        if (!glassMode) return "transparent"
        return alpha(accent, isLight ? 0.50 : 0.54)
    }

    // Panel body: opaque tonal surface, with a stronger glass tint in Glass.
    function surfacePanelFor(accent) {
        if (!glassMode)
            return surfaceContainer
        return mix(panelShade, accent, isLight ? 0.10 : 0.13)
    }

    // ─── TASK TAB LEVEL ───
    function surfaceFillTask(accent) {
        if (!glassMode)
            return materialTintCard(accent)
        return isLight
            ? alpha(mix(inkSurf, accent, 0.45), 0.075)
            : alpha(mix(surfaceVariant, accent, 0.70), 0.20)
    }

    function surfaceBorderTask(accent) {
        if (!glassMode) return outlineVariant
        return isLight
            ? alpha(mix(outline, accent, 0.55), 0.38)
            : alpha(mix(outline, accent, 0.78), 0.40)
    }

    function surfaceActiveFillTask(accent) {
        if (glassMode) return alpha(accent, isLight ? 0.18 : 0.22)
        return containerFor(accent)
    }

    function surfaceFillTaskCard(accent) {
        if (glassMode) return surfaceFillTask(accent)
        return materialTintSubcard(accent)
    }

    function surfaceBorderTaskCard(accent) {
        if (glassMode) return surfaceBorderTask(accent)
        return outlineVariant
    }

    function surfaceActiveBorderTask(accent) {
        if (!glassMode) return "transparent"
        return alpha(accent, isLight ? 0.46 : 0.50)
    }

    // ─── LAUNCHER LEVEL ───
    function surfaceFillLauncher(accent) {
        if (!glassMode)
            return materialTintCard(accent)
        return isLight
            ? alpha(mix(inkSurf, accent, 0.45), 0.065)
            : alpha(mix(surfaceVariant, accent, 0.70), 0.16)
    }

    function surfaceControlFillLauncher(accent) {
        if (!glassMode)
            return materialTintControl(accent)
        return isLight
            ? alpha(mix(inkSurf, accent, 0.40), 0.058)
            : alpha(mix(surfaceVariant, accent, 0.65), 0.13)
    }

    function surfaceBorderLauncher(accent) {
        if (!glassMode) return outlineVariant
        return isLight
            ? alpha(mix(outline, accent, 0.55), 0.32)
            : alpha(mix(outline, accent, 0.78), 0.34)
    }

    function surfaceControlBorderLauncher(accent) {
        if (!glassMode) return outlineVariant
        return isLight
            ? alpha(mix(outline, accent, 0.50), 0.28)
            : alpha(mix(outline, accent, 0.72), 0.30)
    }

    function surfaceHoverLauncher(accent) {
        if (glassMode) return hoverLayer()
        return hoverOn(surfaceContainerHighest)
    }

    function surfaceActiveFillLauncher(accent) {
        if (glassMode) return alpha(accent, isLight ? 0.19 : 0.22)
        return containerFor(accent)
    }

    function surfaceActiveBorderLauncher(accent) {
        if (!glassMode) return "transparent"
        return alpha(accent, isLight ? 0.48 : 0.50)
    }

    // ─── FLAT SURFACE OVERLAY ───
    // For container backgrounds that used direct Theme.alpha(...).
    function surfaceOverlay(color, opacity, baseColor) {
        if (glassMode)
            return alpha(color, opacity)
        return mix(baseColor === undefined ? surface : baseColor, color, opacity)
    }

    // ─── DROPDOWNS: OPAQUE IN BOTH THEMES ───
    function dropdownFill(accent) {
        if (!glassMode) return materialTintControl(accent)
        return mix(surface, accent, isLight ? 0.10 : 0.16)
    }

    function dropdownHover(accent) {
        return hoverOn(dropdownFill(accent))
    }

    function dropdownActiveFill(accent) {
        return secondaryContainer
    }

    function dropdownBorder(accent) {
        if (!glassMode) return outlineVariant
        return mix(outlineVariant, accent, 0.42)
    }

    // ─── GLASS ACCENT MAP ───
    readonly property color glassAccentHome: primary
    readonly property color glassAccentSystem: primary
    readonly property color glassAccentPrivacy: secondary
    readonly property color glassAccentQuickSettings: tertiary
    readonly property color glassAccentCalendar: secondary
    readonly property color glassAccentWeather: tertiary
    readonly property color glassAccentStopwatch: primary
    readonly property color glassAccentTimer: secondary
    readonly property color glassAccentTasks: tertiary
    readonly property color glassAccentSettings: primary
    readonly property color glassAccentWifi: primary
    readonly property color glassAccentBluetooth: secondary
    readonly property color glassAccentVpn: tertiary
    readonly property color glassAccentMedia: secondary
    readonly property color glassAccentAudio: tertiary
    readonly property color glassAccentAssistant: secondary
    readonly property color glassAccentTranslator: tertiary
    readonly property color glassAccentNotifications: primary
    readonly property color glassAccentLauncher: secondary
    readonly property color glassAccentTaskTodo: primary
    readonly property color glassAccentTaskOngoing: secondary
    readonly property color glassAccentTaskDone: tertiary
    readonly property color glassAccentTranslateSource: primary
    readonly property color glassAccentTranslateTarget: tertiary

    // ─── TYPOGRAPHY ───
    readonly property string fontFamily: "JetBrainsMono Nerd Font"

    readonly property real barPillBorderWidth: glassMode ? 2 : 1

    function barPillBorderColor() {
        return alpha(outline, glassMode ? 0.30 : 0.18)
    }

    function barPillBackgroundColor() {
        if (glassMode)
            return alpha(surfaceVariant, 0.6)
        if (isLight)
            return surfaceContainerHigh
        return surfaceContainerHighest
    }

    function applyFromParsed(colors) {
        if (colors.background !== undefined) background = colors.background
        if (colors.onBackground !== undefined) inkBg = colors.onBackground
        if (colors.surface !== undefined) surface = colors.surface
        if (colors.onSurface !== undefined) inkSurf = colors.onSurface
        if (colors.surfaceVariant !== undefined) surfaceVariant = colors.surfaceVariant
        if (colors.onSurfaceVariant !== undefined) inkSurfVar = colors.onSurfaceVariant
        if (colors.surfaceDim !== undefined) surfaceDim = colors.surfaceDim
        if (colors.surfaceBright !== undefined) surfaceBright = colors.surfaceBright
        if (colors.surfaceContainerLowest !== undefined) surfaceContainerLowest = colors.surfaceContainerLowest
        if (colors.surfaceContainerLow !== undefined) surfaceContainerLow = colors.surfaceContainerLow
        if (colors.surfaceContainer !== undefined) surfaceContainer = colors.surfaceContainer
        if (colors.surfaceContainerHigh !== undefined) surfaceContainerHigh = colors.surfaceContainerHigh
        if (colors.surfaceContainerHighest !== undefined) surfaceContainerHighest = colors.surfaceContainerHighest
        if (colors.surfaceTint !== undefined) surfaceTint = colors.surfaceTint
        if (colors.primary !== undefined) primary = colors.primary
        if (colors.onPrimary !== undefined) inkPrim = colors.onPrimary
        if (colors.primaryContainer !== undefined) primaryContainer = colors.primaryContainer
        if (colors.onPrimaryContainer !== undefined) inkPrimCont = colors.onPrimaryContainer
        if (colors.secondary !== undefined) secondary = colors.secondary
        if (colors.onSecondary !== undefined) inkSec = colors.onSecondary
        if (colors.secondaryContainer !== undefined) secondaryContainer = colors.secondaryContainer
        if (colors.onSecondaryContainer !== undefined) inkSecCont = colors.onSecondaryContainer
        if (colors.tertiary !== undefined) tertiary = colors.tertiary
        if (colors.onTertiary !== undefined) inkTer = colors.onTertiary
        if (colors.tertiaryContainer !== undefined) tertiaryContainer = colors.tertiaryContainer
        if (colors.onTertiaryContainer !== undefined) inkTerCont = colors.onTertiaryContainer
        if (colors.error !== undefined) err = colors.error
        if (colors.onError !== undefined) inkErr = colors.onError
        if (colors.errorContainer !== undefined) errContainer = colors.errorContainer
        if (colors.onErrorContainer !== undefined) inkErrCont = colors.onErrorContainer
        if (colors.outline !== undefined) outline = colors.outline
        if (colors.outlineVariant !== undefined) outlineVariant = colors.outlineVariant
        if (colors.shadow !== undefined) colorShadow = colors.shadow
        if (colors.scrim !== undefined) scrim = colors.scrim
        if (colors.inverseSurface !== undefined) inverseSurface = colors.inverseSurface
        if (colors.inverseOnSurface !== undefined) inverseOnSurface = colors.inverseOnSurface
        if (colors.inversePrimary !== undefined) inversePrimary = colors.inversePrimary
        if (colors.onBackgroundMuted !== undefined) inkBgMuted = colors.onBackgroundMuted
        themeUpdated()
    }
}
