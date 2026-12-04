import QtTest
import "../../core/shell"

TestCase {
    id: test
    name: "ScreenRegistry"

    ScreenRegistry { id: registry }

    function test_hiddenScreenStaysOutOfTabs() {
        compare(registry.screens.length, 7)
        compare(registry.visibleScreens.length, 6)
        verify(registry.visibleScreens.every(entry => !entry.hidden))
        verify(registry.visibleScreens.some(entry => entry.id === "library"))
        verify(registry.visibleScreens.some(entry => entry.id === "captures"))
        verify(registry.visibleScreens.some(entry => entry.id === "achievements"))
        verify(registry.visibleScreens.some(entry => entry.id === "settings"))
        verify(!registry.visibleScreens.some(entry => entry.id === "test1"))
    }

    function test_aliasesResolveToScreens() {
        verify(registry.screens.some(entry => (entry.aliases ?? []).includes("configuracion")))
        verify(registry.screens.some(entry => (entry.aliases ?? []).includes("logros")))
        verify(registry.screens.some(entry => (entry.aliases ?? []).includes("capturas")))
        verify(registry.screens.some(entry => (entry.aliases ?? []).includes("biblioteca")))
    }
}
