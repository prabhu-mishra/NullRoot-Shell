import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

// Language & region: how times and dates look, the time zone, clocks for
// other cities, and the language apps use.
Page {
    id: page
    title: "Language & region"
    sub: "Time, date, weather place and language."

    readonly property string tool: Quickshell.shellDir + "/scripts/region.sh"
    property var st: ({})
    property string query: ""
    Component.onCompleted: { status.running = true; WorldClock.loadAll() }
    Process { id: status; command: ["bash", page.tool, "status"]
        stdout: StdioCollector { onStreamFinished: { try { page.st = JSON.parse(text) } catch (e) {} } } }
    Timer { id: recheck; interval: 4000; repeat: true; property int n: 0; onTriggered: { status.running = true; if (++n > 30) stop() } }
    function inTerminal(args, what) {
        Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "terminal", "-e", "sh", "-c",
            "echo 'NullRoot: " + what + "'; echo; bash '" + tool + "' " + args + "; echo; read -p 'Press Enter to close' _"])
        recheck.n = 0; recheck.start()
    }
    readonly property var matches: {
        const q = query.trim().toLowerCase().replace(/ /g, "_")
        if (q.length < 2) return []
        return WorldClock.all.filter(z => z.toLowerCase().includes(q)).slice(0, 8)
    }

    SettingGroup {
        title: "Times and dates"
        SettingRow {
            icon: "event"
            find: "How times and dates look | clock format"
            title: Fmt.time(new Date()) + "  ·  " + Fmt.full(new Date())
            sub: "How the bar, lock screen and widgets show it"
        }
        SwitchRow { key: "clock24h"; icon: "schedule"; title: "24-hour clock" }
        ChoiceRow {
            key: "dateOrder"; icon: "calendar_month"; title: "Date order"
            options: [{ label: "6 December", value: "dmy" }, { label: "December 6", value: "mdy" }]
        }
        ChoiceRow {
            key: "weekStart"; icon: "date_range"; title: "Week starts on"
            options: [{ label: "Monday", value: 1 }, { label: "Sunday", value: 0 }]
        }
        ChoiceRow {
            key: "weatherUnit"; icon: "thermostat"; title: "Temperature"
            options: [{ label: "Celsius", value: "c" }, { label: "Fahrenheit", value: "f" }]
        }
    }

    SettingGroup {
        title: "Weather"
        SettingRow {
            icon: "location_on"
            find: "Place for the weather | city location"
            title: Weather.hasPlace ? Config.o.weatherPlace : "Your place"
            sub: Weather.locating ? "Finding your place…"
                 : Weather.hasPlace ? (Weather.now ? Math.round(Weather.now.temp) + Weather.unit + " · " + Weather.words(Weather.now.code) : "Loading…")
                                      + (Config.o.weatherAuto ? " · found from your internet address" : " · chosen by you")
                 : Weather.error || "Type a city for the clock's weather and sunset times. Only its location is sent to Open-Meteo (free, no account)."
            wide: true
            Column {
                width: parent.width
                spacing: 6
                Row {
                    width: parent.width
                    spacing: 8
                    TextBox {
                        id: city
                        width: parent.width - (forgetPlace.visible ? forgetPlace.width + 8 : 0)
                        placeholderText: Config.o.weatherAuto ? "Somewhere else? Search a city…" : "Search a city…"
                        onTextEdited: searchTimer.restart()
                        Timer { id: searchTimer; interval: 400; onTriggered: Weather.search(city.text) }
                    }
                    Chip { id: forgetPlace; visible: Weather.hasPlace; anchors.verticalCenter: parent.verticalCenter; icon: "close"; text: "Forget"; onClicked: Weather.forget() }
                }
                Flow {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: Weather.found
                        Chip {
                            required property var modelData
                            icon: "location_on"
                            text: modelData.name + (modelData.admin1 ? ", " + modelData.admin1 : "") + (modelData.country_code ? " · " + modelData.country_code : "")
                            onClicked: { Weather.choose(modelData); city.text = "" }
                        }
                    }
                }
            }
        }
        SwitchRow {
            icon: "my_location"
            title: "Find my place by itself"
            sub: "From your internet address (ipwho.is), checked again every few hours so it follows you. A VPN shows the VPN's city. Picking a city above turns this off."
            checked: Config.o.weatherAuto
            onToggled: on => Weather.setAuto(on)
            Chip {
                visible: Config.o.weatherAuto
                icon: "refresh"; text: Weather.locating ? "Finding…" : "Find now"
                onClicked: Weather.locate()
            }
        }
    }

    SettingGroup {
        title: "Time zone and world clock"
        SettingRow {
            icon: "public"
            find: "Time zone | city clock"
            title: page.st.timezone ? WorldClock.city(page.st.timezone) + "  ·  " + page.st.timezone : "Time zone"
            sub: (page.st.ntp ? "The time is set from the internet. " : "") + "Search a city to change it, or to add its clock to the clock popup in the bar."
        }
        TextBox {
            width: parent.width
            placeholderText: "Search a city: Tokyo, London, New York…"
            onTextChanged: page.query = text
        }
        Repeater {
            model: page.matches
            SettingRow {
                required property string modelData
                icon: "location_city"
                title: WorldClock.city(modelData)
                sub: modelData
                Row {
                    spacing: 6
                    Chip { size: 32; icon: "more_time"; text: "Add clock"; enabled: !WorldClock.zones.includes(modelData); onClicked: WorldClock.add(modelData) }
                    Chip { size: 32; icon: "my_location"; text: "My time zone"; visible: modelData !== page.st.timezone
                           onClicked: page.inTerminal("timezone '" + modelData + "'", "time zone") }
                }
            }
        }
        Repeater {
            model: WorldClock.zones
            SettingRow {
                required property string modelData
                icon: "schedule"
                title: WorldClock.city(modelData) + "  ·  " + WorldClock.label(modelData)
                sub: WorldClock.diff(modelData)
                IconButton { size: 34; icon: "close"; onClicked: WorldClock.remove(modelData) }
            }
        }
    }

    SettingGroup {
        title: "Language"
        SettingRow {
            icon: "translate"
            title: "Apps use " + (page.st.lang || "…")
            sub: "Pick the language for your apps (Firefox, Files, menus). Asks for your password, and works after you log in again. NullRoot's own words stay in English for now."
            wide: true
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: [
                        { t: "English (US)", v: "en_US.UTF-8" }, { t: "English (UK)", v: "en_GB.UTF-8" }, { t: "English (India)", v: "en_IN.UTF-8" },
                        { t: "हिन्दी", v: "hi_IN.UTF-8" }, { t: "বাংলা", v: "bn_IN.UTF-8" }, { t: "தமிழ்", v: "ta_IN.UTF-8" },
                        { t: "Español", v: "es_ES.UTF-8" }, { t: "Français", v: "fr_FR.UTF-8" }, { t: "Deutsch", v: "de_DE.UTF-8" },
                        { t: "Português", v: "pt_BR.UTF-8" }, { t: "日本語", v: "ja_JP.UTF-8" }, { t: "中文", v: "zh_CN.UTF-8" }
                    ]
                    Chip {
                        required property var modelData
                        size: 32; text: modelData.t
                        selected: page.st.lang === modelData.v
                        onClicked: if (!selected) page.inTerminal("lang " + modelData.v, "language")
                    }
                }
            }
        }
    }
}
