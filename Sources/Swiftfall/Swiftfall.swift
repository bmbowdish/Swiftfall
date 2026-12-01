import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Swiftfall is a wrapper for the Scryfall API (https://scryfall.com/docs/api).
///
/// Every endpoint is available in two flavours:
/// * a synchronous, throwing version (`try Swiftfall.getCard(exact: "Black Lotus")`)
/// * an `async` version with the same name (`try await Swiftfall.getCard(exact: "Black Lotus")`)
///
/// All requests send the `User-Agent` and `Accept` headers Scryfall requires,
/// and are spaced out to respect Scryfall's published rate limits.
public class Swiftfall {

    // MARK: - Configuration

    /// Base URL of the Scryfall API.
    static let scryfall = "https://api.scryfall.com/"

    /// The `User-Agent` header sent with every request.
    ///
    /// Scryfall requires this to describe your application accurately,
    /// e.g. `"MyDeckApp/1.4"`. Set it once at launch.
    public static var userAgent = "Swiftfall/2.0"

    /// The `Accept` header sent with every request (required by Scryfall).
    public static var accept = "application/json;q=0.9,*/*;q=0.8"

    /// The `URLSession` used for requests.
    public static var session: URLSession = .shared

    /// When `true` (the default), requests are delayed as needed to stay under
    /// Scryfall's rate limits: 2/second for search, named, random and collection,
    /// 10/minute for the manifest, and 10/second for everything else.
    /// After an HTTP 429, all requests wait out Scryfall's 30 second penalty.
    public static var rateLimitingEnabled = true

    // MARK: - Request building

    struct APIRequest {
        var url: URL
        var method = "GET"
        var body: Data? = nil

        /// Builds a request for `https://api.scryfall.com/<path components>?<query>`.
        /// Path components and query values are percent-encoded.
        init(path: [String], query: [(String, String?)] = []) throws {
            var string = Swiftfall.scryfall + path.map(Swiftfall.percentEncode).joined(separator: "/")
            let items = query.compactMap { key, value in value.map { "\(key)=\(Swiftfall.percentEncode($0))" } }
            if !items.isEmpty {
                string += "?" + items.joined(separator: "&")
            }
            guard let url = URL(string: string) else { throw SwiftfallError.invalidURL(string) }
            self.url = url
        }

        /// Builds a request for a full URI returned by the API (e.g. `next_page`, `search_uri`).
        init(absolute: String) throws {
            guard let url = URL(string: absolute) else { throw SwiftfallError.invalidURL(absolute) }
            self.url = url
        }
    }

    private static let unreserved = CharacterSet(charactersIn:
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    /// Percent-encodes everything except RFC 3986 unreserved characters,
    /// so values like `+`, `&`, `/` and `'` survive intact.
    static func percentEncode(_ string: String) -> String {
        return string.addingPercentEncoding(withAllowedCharacters: unreserved) ?? string
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }

    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        return encoder
    }

    // MARK: - Transport

    /// Sends a request and decodes the response, calling `completion` exactly once.
    static func send<T: Decodable>(_ request: APIRequest, completion: @escaping (Result<T, Error>) -> Void) {
        var urlRequest = URLRequest(url: request.url)
        urlRequest.httpMethod = request.method
        urlRequest.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        urlRequest.setValue(accept, forHTTPHeaderField: "Accept")
        if let body = request.body {
            urlRequest.httpBody = body
            urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let finalRequest = urlRequest
        let delay = RateLimiter.shared.reserve(for: request.url)
        if delay > 0 {
            DispatchQueue.global().asyncAfter(deadline: .now() + delay) {
                startTask(finalRequest, completion: completion)
            }
        } else {
            startTask(finalRequest, completion: completion)
        }
    }

    private static func startTask<T: Decodable>(_ urlRequest: URLRequest, completion: @escaping (Result<T, Error>) -> Void) {
        session.dataTask(with: urlRequest) { data, response, error in
            if let error = error {
                completion(.failure(SwiftfallError.network(error)))
                return
            }
            guard let http = response as? HTTPURLResponse, let data = data else {
                completion(.failure(SwiftfallError.noResponse))
                return
            }
            if http.statusCode == 429 {
                RateLimiter.shared.penalize()
            }
            let decoder = makeDecoder()
            if (200..<300).contains(http.statusCode) {
                do {
                    completion(.success(try decoder.decode(T.self, from: data)))
                } catch {
                    completion(.failure(SwiftfallError.decoding(error)))
                }
            } else if let apiError = try? decoder.decode(ScryfallError.self, from: data) {
                completion(.failure(apiError))
            } else {
                completion(.failure(SwiftfallError.httpStatus(http.statusCode)))
            }
        }.resume()
    }

    /// Synchronous fetch. Blocks the calling thread until the request finishes.
    static func fetch<T: Decodable>(_ request: APIRequest) throws -> T {
        var result: Result<T, Error> = .failure(SwiftfallError.noResponse)
        let semaphore = DispatchSemaphore(value: 0)
        send(request) { (r: Result<T, Error>) in
            result = r
            semaphore.signal()
        }
        semaphore.wait()
        return try result.get()
    }

    /// Asynchronous fetch.
    static func fetchAsync<T: Decodable>(_ request: APIRequest) async throws -> T {
        return try await withCheckedThrowingContinuation { continuation in
            send(request) { (r: Result<T, Error>) in
                continuation.resume(with: r)
            }
        }
    }

    static func fetch<T: Decodable>(path: [String], query: [(String, String?)] = []) throws -> T {
        return try fetch(APIRequest(path: path, query: query))
    }

    static func fetchAsync<T: Decodable>(path: [String], query: [(String, String?)] = []) async throws -> T {
        return try await fetchAsync(APIRequest(path: path, query: query))
    }

    static func fetch<T: Decodable>(uri: String) throws -> T {
        return try fetch(APIRequest(absolute: uri))
    }

    static func fetchAsync<T: Decodable>(uri: String) async throws -> T {
        return try await fetchAsync(APIRequest(absolute: uri))
    }
}

// MARK: - Errors

extension Swiftfall {

    /// An Error object returned by the Scryfall API with a 4XX or 5XX status.
    /// https://scryfall.com/docs/api/errors
    public struct ScryfallError: Codable, Error, CustomStringConvertible {
        /// An integer HTTP status code for this error.
        public let status: Int
        /// A computer-friendly string representing the appropriate HTTP status code.
        public let code: String
        /// A human-readable string explaining the error.
        public let details: String
        /// Additional context for the error, such as `ambiguous`.
        public let type: String?
        /// Non-failure warnings generated by your input, if any.
        public let warnings: [String]?

        public var description: String {
            var text = "Error: \(code) (\(status))\nDetails: \(details)\n"
            if let type = type {
                text += "Type: \(type)\n"
            }
            for warning in warnings ?? [] {
                text += "Warning: \(warning)\n"
            }
            return text
        }
    }

    /// Errors raised by Swiftfall itself rather than by the Scryfall API.
    public enum SwiftfallError: Error, CustomStringConvertible {
        /// A URL could not be built from the given input.
        case invalidURL(String)
        /// The request failed at the network level.
        case network(Error)
        /// The server returned no response or no data.
        case noResponse
        /// The server returned an error status without a Scryfall Error object.
        case httpStatus(Int)
        /// The response could not be decoded.
        case decoding(Error)
        /// The endpoint no longer exists in the Scryfall API.
        case endpointRemoved(String)

        public var description: String {
            switch self {
            case .invalidURL(let url): return "Invalid URL: \(url)"
            case .network(let error): return "Network error: \(error)"
            case .noResponse: return "No response from Scryfall."
            case .httpStatus(let status): return "HTTP status \(status)."
            case .decoding(let error): return "Decoding error: \(error)"
            case .endpointRemoved(let message): return message
            }
        }
    }
}

// MARK: - Rate limiting

/// Spaces requests out to stay under https://scryfall.com/docs/api/rate-limits
///
/// Intervals include a small safety margin so network jitter can't push two requests
/// into the same window. Search, named, random and collection share one budget.
final class RateLimiter {
    static let shared = RateLimiter()

    private let lock = NSLock()
    private var nextAllowed: [String: Date] = [:]

    static let limits: [(prefixes: [String], bucket: String, interval: TimeInterval)] = [
        (["/cards/search", "/cards/named", "/cards/random", "/cards/collection"], "cards-heavy", 0.55),
        (["/cards/manifest"], "manifest", 6.5),
    ]
    static let generalInterval: TimeInterval = 0.1
    /// How long Scryfall blocks a client after an HTTP 429.
    static let penaltyInterval: TimeInterval = 30

    /// Reserves a slot for a request and returns how long to wait before sending it.
    func reserve(for url: URL) -> TimeInterval {
        guard Swiftfall.rateLimitingEnabled, url.host == "api.scryfall.com" else { return 0 }
        let limit = RateLimiter.limits.first { $0.prefixes.contains { url.path.hasPrefix($0) } }
        let bucket = limit?.bucket ?? "*"
        let interval = limit?.interval ?? RateLimiter.generalInterval

        lock.lock()
        defer { lock.unlock() }

        let now = Date()
        let at = max(now, nextAllowed[bucket] ?? now, nextAllowed["penalty"] ?? now)
        nextAllowed[bucket] = at.addingTimeInterval(interval)
        return at.timeIntervalSince(now)
    }

    /// Called after an HTTP 429: holds every request for Scryfall's 30 second penalty window.
    func penalize() {
        guard Swiftfall.rateLimitingEnabled else { return }
        lock.lock()
        defer { lock.unlock() }
        nextAllowed["penalty"] = Date().addingTimeInterval(RateLimiter.penaltyInterval)
    }
}
