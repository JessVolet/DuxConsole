import QtQuick

QtObject {
    readonly property var screens: [
        { id: "home", labelKey: "nav.home", icon: "home", source: "../../screens/slides/HomeScreen.qml" },
        { id: "test2", labelKey: "nav.sound", icon: "volume_up", source: "../../screens/slides/AudioScreen.qml", aliases: ["sound", "audio"] },
        { id: "captures", labelKey: "nav.captures", icon: "screenshot_monitor", source: "../../screens/slides/CapturesScreen.qml", aliases: ["capturas", "capture"] },
        { id: "achievements", labelKey: "nav.achievements", icon: "emoji_events", source: "../../screens/slides/AchievementsScreen.qml", aliases: ["logros", "achievement"] },
        { id: "library", labelKey: "nav.library", icon: "sports_esports", source: "../../screens/library/LibraryScreen.qml", aliases: ["biblioteca", "games", "juegos"] },
        { id: "settings", labelKey: "nav.settings", icon: "settings", source: "../../screens/slides/SettingsScreen.qml", aliases: ["configuracion", "configuración", "ajustes", "config"] },
        { id: "test1", labelKey: "nav.lab", icon: "science", source: "../../screens/slides/TestScreen.qml", hidden: true, aliases: ["lab", "laboratorio", "test"] }
    ]

    readonly property var visibleScreens: screens.filter(entry => !entry.hidden)
}
