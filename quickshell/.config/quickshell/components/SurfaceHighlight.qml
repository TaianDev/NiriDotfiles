import QtQuick
import "../core"

// Theme-aware highlight: visible in Glass, hidden in Material.
GlassHighlight {
    visible: Theme.glassMode
}
