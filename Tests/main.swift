import Foundation
@_silgen_name("noir_chip_temp") func thermalProbe() -> Double
@_silgen_name("noir_power") func powerProbe(_ percentage: UnsafeMutablePointer<Int32>, _ charging: UnsafeMutablePointer<Int32>, _ onBattery: UnsafeMutablePointer<Int32>) -> Int32

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fputs("FAIL: \(message)\n",stderr); exit(1) }
}
check(NOIRTheme.resolve(nil) == .emerald && NOIRTheme.resolve("unknown") == .emerald, "default theme")
for theme in NOIRTheme.allCases { check(NOIRTheme.resolve(theme.rawValue) == theme, "theme \(theme.rawValue)") }
check(NOIRAnimationSpeed.resolve(nil) == .normal && NOIRAnimationSpeed.resolve("invalid") == .normal, "default animation speed")
check(NOIRAnimationSpeed.slow.durationMultiplier == 1.5 && NOIRAnimationSpeed.normal.durationMultiplier == 1 && NOIRAnimationSpeed.fast.durationMultiplier == 0.65, "animation speed durations")
check(Telemetry.uptimeText(4*3600+12*60) == "UP 4H 12M", "hour uptime")
check(Telemetry.uptimeText(2*86400+5*3600) == "UP 2D 5H", "day uptime")
var batteryPercent: Int32 = 0, charging: Int32 = 0, batteryPower: Int32 = 0
let batteryFound = powerProbe(&batteryPercent,&charging,&batteryPower)
check(batteryFound == 0 || (batteryFound == 1 && (0...100).contains(batteryPercent)), "power source range")
let valid = Data("{\"current\":{\"temperature_2m\":18.5,\"weather_code\":71}}".utf8)
check(WeatherService.parseWeather(valid)?.1 == "SNOW", "weather code")
check(WeatherService.parseWeather(Data("{}".utf8)) == nil, "missing weather")
check(WeatherService.parseWeather(Data(repeating:65,count:8193)) == nil, "response size")
for temperature in [-100.0,70.0] {
    let data = Data("{\"current\":{\"temperature_2m\":\(temperature),\"weather_code\":0}}".utf8)
    check(WeatherService.parseWeather(data)?.0 == temperature, "temperature boundary \(temperature)")
}
for temperature in ["-100.01","70.01","NaN"] {
    let data = Data("{\"current\":{\"temperature_2m\":\(temperature),\"weather_code\":0}}".utf8)
    check(WeatherService.parseWeather(data) == nil, "invalid temperature \(temperature)")
}
for code in [-1,100] {
    let data = Data("{\"current\":{\"temperature_2m\":10,\"weather_code\":\(code)}}".utf8)
    check(WeatherService.parseWeather(data) == nil, "invalid weather code \(code)")
}
for (code, expected) in [(1,"CLEAR"),(2,"CLOUDY"),(3,"OVERCAST")] {
    let data = Data("{\"current\":{\"temperature_2m\":10,\"weather_code\":\(code)}}".utf8)
    check(WeatherService.parseWeather(data)?.1 == expected, "weather code \(code)")
}
check(WeatherService.fahrenheit(from:0) == 32, "freezing point")
check(WeatherService.fahrenheit(from:100) == 212, "boiling point")
check(WeatherService.temperatureText(-0.01) == "0.0", "negative zero temperature")
check(WeatherService.temperatureText(-0.2) == "-0.2", "negative temperature")
check(WeatherService.retryDelay(after:1) == 60 && WeatherService.retryDelay(after:2) == 300 && WeatherService.retryDelay(after:3) == 900 && WeatherService.retryDelay(after:4) == 900, "retry delays")
let weatherURL = URL(string:"https://api.open-meteo.com/v1/forecast")!
let goodResponse = HTTPURLResponse(url:weatherURL,statusCode:200,httpVersion:nil,headerFields:nil)!
check(WeatherService.validResponse(goodResponse,data:valid,error:nil), "valid response")
let badStatus = HTTPURLResponse(url:weatherURL,statusCode:503,httpVersion:nil,headerFields:nil)!
check(!WeatherService.validResponse(badStatus,data:valid,error:nil), "status check")
let badHost = HTTPURLResponse(url:URL(string:"https://example.com/v1/forecast")!,statusCode:200,httpVersion:nil,headerFields:nil)!
check(!WeatherService.validResponse(badHost,data:valid,error:nil), "host check")
check(!WeatherService.validResponse(goodResponse,data:Data(repeating:65,count:8193),error:nil), "response byte limit")
check(!WeatherService.validResponse(goodResponse,data:valid,error:URLError(.timedOut)), "transport error")
let rates = Telemetry.networkRates(received:3_000_000,sent:2_000_000,previous:(1_000_000,1_000_000),elapsed:2)
check(rates.0 == 1 && rates.1 == 0.5, "network rates")
let reset = Telemetry.networkRates(received:1,sent:1,previous:(100,100),elapsed:1)
check(reset.0 == 0 && reset.1 == 0, "counter reset")
let high = Telemetry.networkRates(received:10_000_000_000,sent:9_000_000_000,previous:(5_000_000_000,4_000_000_000),elapsed:5)
check(high.0 == 1000 && high.1 == 1000, "64-bit byte counters")
let shortInterval = Telemetry.networkRates(received:100_000,sent:100_000,previous:(0,0),elapsed:0.01)
check(shortInterval.0 == 1 && shortInterval.1 == 1, "minimum elapsed time")
let chipTemperature = thermalProbe()
check(chipTemperature.isNaN || (10...110).contains(chipTemperature), "thermal smoke test")
print("All focused tests passed")
