import Foundation
import CoreLocation

final class WeatherService: NSObject, CLLocationManagerDelegate, URLSessionTaskDelegate {
    private let manager = CLLocationManager()
    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.timeoutIntervalForRequest = 10
        configuration.timeoutIntervalForResource = 15
        return URLSession(configuration:configuration, delegate:self, delegateQueue:nil)
    }()
    private var coordinates: (Double, Double)?
    private var lastFetch = Date.distantPast
    private var locationPending = false
    private var requestPending = false
    private var lastAuthorization: CLAuthorizationStatus = .notDetermined
    private var failureCount = 0
    private var nextAttemptAt = Date.distantPast
    var enabled = true { didSet { if !enabled { update("WEATHER OFF") } else { refresh(force:true) } } }
    var fahrenheit = false { didSet { if enabled { refresh(force:true) } } }
    var refreshMinutes = 30
    var summary = "LOCATION PENDING"
    var onChange: ((String) -> Void)?

    override init() {
        super.init()
        lastAuthorization = manager.authorizationStatus
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    private func update(_ text: String) {
        summary = text
        onChange?(text)
    }

    static func retryDelay(after failures: Int) -> TimeInterval {
        switch failures {
        case ...1: return 60
        case 2: return 300
        default: return 900
        }
    }

    private func recordFailure(_ message: String) {
        failureCount += 1
        nextAttemptAt = Date().addingTimeInterval(Self.retryDelay(after:failureCount))
        update(message)
    }

    func refresh(force: Bool = false) {
        guard enabled else { update("WEATHER OFF"); return }
        guard CLLocationManager.locationServicesEnabled() else { update("LOCATION OFF"); return }
        guard manager.authorizationStatus != .denied && manager.authorizationStatus != .restricted else { update("LOCATION OFF"); return }
        guard !locationPending && !requestPending else { return }
        guard Date() >= nextAttemptAt else { return }
        if !force && coordinates != nil && Date().timeIntervalSince(lastFetch) < Double(refreshMinutes * 60) { return }
        locationPending = true
        manager.requestLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        locationPending = false
        guard enabled, let location = locations.last else { return }
        // One decimal degree keeps the request at roughly city scale.
        let latitude = (location.coordinate.latitude * 10).rounded() / 10
        let longitude = (location.coordinate.longitude * 10).rounded() / 10
        coordinates = (latitude, longitude)
        fetch(latitude, longitude)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationPending = false
        if (error as? CLError)?.code == .denied {
            update("LOCATION OFF")
        } else {
            recordFailure("LOCATION UNAVAILABLE")
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        let changed = status != lastAuthorization
        lastAuthorization = status
        if status == .denied || status == .restricted {
            locationPending = false
            update("LOCATION OFF")
        } else if status == .authorizedAlways {
            failureCount = 0
            nextAttemptAt = .distantPast
            if changed && enabled { refresh(force:true) }
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        // Never forward even rounded coordinates to a different URL.
        completionHandler(nil)
    }

    static func parseWeather(_ data: Data) -> (Double, String)? {
        guard data.count <= 8192,
              let root = try? JSONSerialization.jsonObject(with:data) as? [String:Any],
              let current = root["current"] as? [String:Any],
              let temperature = current["temperature_2m"] as? Double,
              temperature.isFinite, (-100...70).contains(temperature),
              let code = current["weather_code"] as? Int, (0...99).contains(code) else { return nil }
        let condition: String
        switch code {
        case 0,1: condition = "CLEAR"
        case 2: condition = "CLOUDY"
        case 3: condition = "OVERCAST"
        case 45,48: condition = "FOG"
        case 51...67,80...82: condition = "RAIN"
        case 71...77,85,86: condition = "SNOW"
        case 95...99: condition = "STORM"
        default: condition = "OVERCAST"
        }
        return (temperature,condition)
    }

    static func validResponse(_ response: URLResponse?, data: Data?, error: Error?) -> Bool {
        guard error == nil, let data,
              let http = response as? HTTPURLResponse,
              http.statusCode == 200,
              http.url?.scheme == "https",
              http.url?.host == "api.open-meteo.com",
              data.count <= 8192 else { return false }
        return true
    }

    static func fahrenheit(from celsius: Double) -> Double { celsius * 9 / 5 + 32 }

    static func temperatureText(_ displayTemperature: Double) -> String {
        let rounded = (displayTemperature * 10).rounded() / 10
        let safe = rounded == 0 ? 0.0 : rounded
        return String(format:"%.1f",safe)
    }

    private func fetch(_ latitude: Double, _ longitude: Double) {
        var parts = URLComponents(string:"https://api.open-meteo.com/v1/forecast")!
        parts.queryItems = [
            URLQueryItem(name:"latitude", value:String(format:"%.1f",latitude)),
            URLQueryItem(name:"longitude", value:String(format:"%.1f",longitude)),
            URLQueryItem(name:"current", value:"temperature_2m,weather_code"),
            URLQueryItem(name:"timezone", value:"auto")
        ]
        guard let url = parts.url else { return }
        requestPending = true
        session.dataTask(with:url) { [weak self] data, response, error in
            let valid = WeatherService.validResponse(response, data:data, error:error)
            let parsed = valid ? data.flatMap { WeatherService.parseWeather($0) } : nil
            DispatchQueue.main.async {
                guard let self else { return }
                self.requestPending = false
                guard self.enabled else { self.update("WEATHER OFF"); return }
                guard let (temperature, condition) = parsed else { self.recordFailure("WEATHER UNAVAILABLE"); return }
                self.failureCount = 0
                self.nextAttemptAt = .distantPast
                self.lastFetch = Date()
                let displayTemperature = self.fahrenheit ? Self.fahrenheit(from:temperature) : temperature
                self.update("\(Self.temperatureText(displayTemperature))\(self.fahrenheit ? "°F" : "°C")  /  \(condition)")
            }
        }.resume()
    }
}

