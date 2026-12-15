import QtQuick
import ".."
import "../ui"
import "../settings"
import "../panels"

Item {
    readonly property var kbPage: kbPageSlot.item
    readonly property var sdMotionPage: sdMotionPageSlot.item
    readonly property var sdMusicPage: sdMusicPageSlot.item
    readonly property var settingsAppearancePage: settingsAppearancePageSlot.item
    anchors.top:    parent.top
    anchors.left:   parent.left
    anchors.right:  parent.right
    anchors.bottom: parent.bottom

    SettingsSidebar { id: settingsSidebar }

    Rectangle {
        id: settingsPane
        x: settingsSidebar.width
        y: 12
        width: parent.width - settingsSidebar.width - 12
        height: parent.height - 24
        radius: m3.corner(14)
        color: globalState.alloyGlassEnabled ? ga(pal.alloySurface, globalState.alloyGlassOpacity) : pal.alloySurface
        border.width: 1
        border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength)
        Behavior on color { ColorAnimation { duration: m3.themeSwitching ? 0 : m3.durDefault } }

        SettingsHeader { id: settingsHeader }
    }

    Item {
        id: settingsContent
        x: settingsPane.x
        y: settingsPane.y + settingsHeader.anchors.topMargin + settingsHeader.height
        width:  settingsPane.width
        height: settingsPane.height - settingsHeader.anchors.topMargin - settingsHeader.height
        clip: true
        Spring { id: setPgY; target: 0; token: "spatialDefault"; eps: 0.05 }
        Spring { id: setPgO; target: 1; token: "effectsDefault" }
        Connections {
            target: globalState
            function onSettingsSectionChanged() { setPgY.snap(48); setPgY.target = 0; setPgO.snap(0); setPgO.target = 1; }
        }
        opacity: Math.max(0, Math.min(1, setPgO.value))
        transform: Translate { y: setPgY.value }

        SettingsPageSlot { id: sdHomePageSlot; section: "home"; sourceComponent: Component { SettingsHomePage {} } }

        SettingsPageSlot { section: "alloy"; sourceComponent: Component { AlloyThemePage {} } }
        SettingsPageSlot { section: "activity"; sourceComponent: Component { AlloyActivityPage {} } }
        SettingsPageSlot { section: "privacy"; sourceComponent: Component { AlloyPrivacyPage {} } }

        SettingsPageSlot { id: sdColorPageSlot; section: "color"; sourceComponent: Component { SettingsColorPage {} } }

        SettingsPageSlot { id: sdTypePageSlot; section: "type"; sourceComponent: Component { SettingsTypePage {} } }

        SettingsPageSlot { id: sdShapesPageSlot; section: "shapes"; sourceComponent: Component { SettingsShapesPage {} } }

        SettingsPageSlot { id: sdMotionPageSlot; section: "motion"; sourceComponent: Component { SettingsMotionPage {} } }

        SettingsPageSlot { id: sdCompPageSlot; section: "components"; sourceComponent: Component { SettingsComponentsPage {} } }

        SettingsPageSlot { id: settingsAppearancePageSlot; section: "wallpaper"; sourceComponent: Component { SettingsAppearancePage {} } }

        SettingsPageSlot { id: sdWindowsPageSlot; section: "windows"; sourceComponent: Component { SettingsWindowsPage {} } }

        SettingsPageSlot { id: sdSoundPageSlot; section: "sound"; sourceComponent: Component { SettingsSoundPage {} } }

        SettingsPageSlot { id: sdMusicPageSlot; section: "music"; sourceComponent: Component { SettingsMusicPage {} } }

        SettingsPageSlot { id: settingsConnectionsPageSlot; section: "connections"; sourceComponent: Component { SettingsConnectionsPage {} } }

        SettingsPageSlot { id: settingsGamingPageSlot; section: "gaming hub"; sourceComponent: Component { SettingsGamingPage {} } }

        SettingsPageSlot { id: settingsRecordingPageSlot; section: "screen record"; sourceComponent: Component { SettingsRecordingPage {} } }

        SettingsPageSlot { id: settingsDesktopPageSlot; section: "infinite desktop"; sourceComponent: Component { SettingsDesktopPage {} } }

        SettingsPageSlot { id: kbPageSlot; section: "keyboard"; sourceComponent: Component { SettingsKeyboardPage {} } }

        SettingsPageSlot { id: settingsPowerPageSlot; section: "power"; sourceComponent: Component { SettingsPowerPage {} } }

        SettingsPageSlot { id: settingsDisplaysPageSlot; section: "displays"; sourceComponent: Component { SettingsDisplaysPage {} } }

        SettingsPageSlot { id: settingsLanguagePageSlot; section: "language"; sourceComponent: Component { SettingsLanguagePage {} } }

        SettingsPageSlot { id: settingsAccountPageSlot; section: "account"; sourceComponent: Component { SettingsAccountPage {} } }

        SettingsPageSlot { id: settingsSystemPageSlot; section: "system"; sourceComponent: Component { SettingsSystemPage {} } }
    }
}
