pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Weather from Open-Meteo (free, no key). Your place is found from your
// internet address (ipwho.is, geojs.io as a fallback; no account) and checked
// again every few hours, so it follows you when you travel. Choosing a city by
// hand in Settings → Language & region → Weather turns that off. Only the
// place's coordinates are sent to Open-Meteo.
// Also gives today's sunrise/sunset to Night light.
Singleton {
    id: root
    readonly property bool ready: Config.o.weatherPlace !== "" && now !== null
    readonly property bool hasPlace: Config.o.weatherPlace !== ""
    property var now: null        // { temp, feels, code, wind, humidity, isDay }
    property var days: []         // [{ date, max, min, code, rain }]
    property var hours: []        // next 12 h: [{ time, temp, code }]
    property real sunrise: 0      // epoch ms, today
    property real sunset: 0
    property string error: ""
    property var found: []        // search results while choosing a place

    readonly property string unit: Config.o.weatherUnit === "f" ? "°F" : "°"

    // WMO weather code → [Material Symbol, words]
    function info(code, day) {
        const c = code ?? 0
        if (c === 0) return [day === false ? "clear_night" : "clear_day", "Clear"]
        if (c <= 2) return [day === false ? "partly_cloudy_night" : "partly_cloudy_day", "Partly cloudy"]
        if (c === 3) return ["cloud", "Cloudy"]
        if (c <= 48) return ["foggy", "Fog"]
        if (c <= 57) return ["rainy_light", "Drizzle"]
        if (c <= 67) return ["rainy", "Rain"]
        if (c <= 77) return ["weather_snowy", "Snow"]
        if (c <= 82) return ["rainy_heavy", "Showers"]
        if (c <= 86) return ["weather_snowy", "Snow showers"]
        return ["thunderstorm", "Thunderstorm"]
    }
    function icon(code, day) { return info(code, day)[0] }
    function words(code) { return info(code)[1] }

    function refresh() {
        if (!hasPlace || fetch.running) return
        const f = Config.o.weatherUnit === "f" ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : ""
        fetch.command = ["curl", "-sf", "--max-time", "15",
            "https://api.open-meteo.com/v1/forecast?latitude=" + Config.o.weatherLat + "&longitude=" + Config.o.weatherLon
            + "&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m,relative_humidity_2m,is_day"
            + "&hourly=temperature_2m,weather_code&forecast_hours=13"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max"
            + "&timezone=auto&forecast_days=6" + f]
        fetch.running = true
    }
    function search(name) {
        if (!name.trim()) { found = []; return }
        finder.command = ["curl", "-sf", "--max-time", "10", "-G", "https://geocoding-api.open-meteo.com/v1/search",
                          "--data-urlencode", "name=" + name.trim(), "-d", "count=6"]
        finder.running = true
    }
    function choose(place) {
        Config.set("weatherAuto", false)          // picked by hand: keep it
        Config.set("weatherLat", place.latitude)
        Config.set("weatherLon", place.longitude)
        Config.set("weatherPlace", place.name + (place.admin1 ? ", " + place.admin1 : "") + (place.country_code ? ", " + place.country_code : ""))
        found = []
        later.restart()
    }
    function forget() { Config.set("weatherPlace", ""); now = null; days = []; hours = [] }

    // ── your place from your internet address ──
    property bool locating: false
    function locate() {
        if (locating) return
        locating = true
        locator.running = true
    }
    function setAuto(on) {
        Config.set("weatherAuto", on)
        if (on) locate()
    }
    Process {
        id: locator
        command: ["sh", "-c", "curl -sf --max-time 8 https://ipwho.is/ || curl -sf --max-time 8 https://get.geojs.io/v1/ip/geo.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.locating = false
                let d = null
                try { d = JSON.parse(text) } catch (e) {}
                const lat = Number(d?.latitude), lon = Number(d?.longitude)
                if (!d || d.success === false || !isFinite(lat) || !isFinite(lon) || (lat === 0 && lon === 0)) {
                    if (!root.hasPlace) root.error = "Couldn't find your place from the internet. Search a city instead."
                    return
                }
                if (!Config.o.weatherAuto) return            // picked by hand meanwhile
                const name = (d.city || d.region || "Here") + (d.region && d.region !== d.city ? ", " + d.region : "")
                             + (d.country_code ? ", " + d.country_code : "")
                // moved less than ~5 km and same name: nothing to do
                const same = Math.abs(lat - Config.o.weatherLat) < 0.05 && Math.abs(lon - Config.o.weatherLon) < 0.05
                if (same && Config.o.weatherPlace === name) return
                Config.set("weatherLat", lat)
                Config.set("weatherLon", lon)
                Config.set("weatherPlace", name)
                later.restart()
            }
        }
        onExited: root.locating = false
    }
    // at start, then every 3 hours (you might have moved); not if a city was picked
    Timer { interval: 3 * 3600 * 1000; repeat: true; running: Config.o.weatherAuto; triggeredOnStart: true; onTriggered: root.locate() }

    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) { root.error = "Can't reach the weather service."; return }
                try {
                    const d = JSON.parse(text), c = d.current, dl = d.daily
                    root.now = { temp: c.temperature_2m, feels: c.apparent_temperature, code: c.weather_code,
                                 wind: c.wind_speed_10m, humidity: c.relative_humidity_2m, isDay: c.is_day === 1 }
                    root.days = dl.time.map((t, i) => ({ date: t, max: dl.temperature_2m_max[i], min: dl.temperature_2m_min[i],
                                                         code: dl.weather_code[i], rain: dl.precipitation_probability_max?.[i] ?? 0 }))
                    root.hours = d.hourly.time.slice(1).map((t, i) => ({ time: t, temp: d.hourly.temperature_2m[i + 1], code: d.hourly.weather_code[i + 1] }))
                    root.sunrise = new Date(dl.sunrise[0]).getTime()
                    root.sunset = new Date(dl.sunset[0]).getTime()
                    root.error = ""
                } catch (e) { root.error = "Weather data looked wrong." }
            }
        }
    }
    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: { try { root.found = JSON.parse(text).results ?? [] } catch (e) { root.found = [] } }
        }
    }
    Timer { id: later; interval: 300; onTriggered: root.refresh() }
    Timer { interval: 20 * 60 * 1000; running: root.hasPlace; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Connections { target: Config.o; function onWeatherUnitChanged() { later.restart() } }
}
