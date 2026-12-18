import Foundation
import Combine

/// One download in progress (or waiting to start).
struct DownloadJob: Identifiable, Equatable {
    let id: UUID
    var url: URL
    var title: String
    var kind: MediaKind
    var isHLS: Bool
    var progress: Double
    var receivedBytes: Int64
    var totalBytes: Int64?
    var startedAt: Date
}

/// A finished temporary file ready to be moved into the offline library.
struct DownloadedFile {
    let tempURL: URL
    let fileExtension: String
}

/// Runs the direct MP4 / M4A downloads and the generic HLS playlist downloads.
/// Every job reports progress and can be cancelled from the library screen.
@MainActor
final class DownloadManager: ObservableObject {
    @Published private(set) var jobs: [DownloadJob] = []
    @Published var errorMessage: String?

    private let library: OfflineLibraryStore

    private var tasks: [UUID: Task<Void, Never>] = [:]
    private var receivers: [UUID: DirectFileReceiver] = [:]

    init(library: OfflineLibraryStore) {
        self.library = library
    }

    var activeCount: Int { jobs.count }

    // MARK: - Start / cancel

    /// Starts a download and returns its job id. The caller has already checked the plan limit.
    @discardableResult
    func start(url: URL, title: String?, kind: MediaKind, isHLS: Bool) -> UUID {
        let id = UUID()
        let trimmed = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let cleanTitle = trimmed.isEmpty ? MediaLink.fallbackTitle(for: url, kind: kind) : String(trimmed.prefix(80))
        let job = DownloadJob(id: id,
                              url: url,
                              title: cleanTitle,
                              kind: kind,
                              isHLS: isHLS,
                              progress: 0,
                              receivedBytes: 0,
                              totalBytes: nil,
                              startedAt: Date())
        jobs.append(job)

        let task = Task<Void, Never> { [weak self] in
            guard let self else { return }
            await self.run(jobID: id, url: url, title: cleanTitle, kind: kind, isHLS: isHLS)
        }
        tasks[id] = task
        return id
    }

    func cancel(id: UUID) {
        tasks[id]?.cancel()
        receivers[id]?.cancel()
        tasks[id] = nil
        receivers[id] = nil
        jobs.removeAll { $0.id == id }
    }

    // MARK: - Worker

    private func run(jobID: UUID, url: URL, title: String, kind: MediaKind, isHLS: Bool) async {
        defer {
            tasks[jobID] = nil
            receivers[jobID] = nil
        }
        do {
            let result: DownloadedFile
            if isHLS {
                result = try await HLSDownloader.download(url: url) { [weak self] progress, received, total in
                    Task { @MainActor in
                        self?.update(jobID, progress: progress, received: received, total: total)
                    }
                }
            } else {
                result = try await downloadDirect(jobID: jobID, url: url)
            }

            if Task.isCancelled { throw CancellationError() }

            let adopted = library.adopt(tempURL: result.tempURL,
                                        title: title,
                                        kind: kind,
                                        sourceURLString: url.absoluteString,
                                        preferredExtension: result.fileExtension)
            jobs.removeAll { $0.id == jobID }
            if adopted == nil {
                throw MediaDownloadError.fileWriteFailed
            }
        } catch {
            jobs.removeAll { $0.id == jobID }
            if Task.isCancelled || error is CancellationError {
                return
            }
            if let mediaError = error as? MediaDownloadError, case .cancelled = mediaError {
                return
            }
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func update(_ jobID: UUID, progress: Double, received: Int64, total: Int64?) {
        guard let index = jobs.firstIndex(where: { $0.id == jobID }) else { return }
        jobs[index].progress = min(max(progress, 0), 1)
        jobs[index].receivedBytes = received
        jobs[index].totalBytes = total
    }

    private func downloadDirect(jobID: UUID, url: URL) async throws -> DownloadedFile {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("snapbox-\(jobID.uuidString).download")
        FileManager.default.createFile(atPath: tempURL.path, contents: nil)
        let ext = url.pathExtension.lowercased().isEmpty ? "mp4" : url.pathExtension.lowercased()

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<DownloadedFile, Error>) in
                let receiver = DirectFileReceiver(tempURL: tempURL,
                                                  onProgress: { [weak self] received, total in
                                                      let progress = total.map { Double(received) / Double(max($0, 1)) } ?? 0
                                                      Task { @MainActor in
                                                          self?.update(jobID, progress: progress, received: received, total: total)
                                                      }
                                                  },
                                                  completion: { [weak self] result in
                                                      Task { @MainActor in
                                                          self?.receivers[jobID] = nil
                                                          switch result {
                                                          case .success(let fileURL):
                                                              continuation.resume(returning: DownloadedFile(tempURL: fileURL, fileExtension: ext))
                                                          case .failure(let error):
                                                              continuation.resume(throwing: error)
                                                          }
                                                      }
                                                  })
                self.receivers[jobID] = receiver
                receiver.start(url: url)
                if Task.isCancelled {
                    receiver.cancel()
                }
            }
        } onCancel: { [weak self] in
            Task { @MainActor in self?.receivers[jobID]?.cancel() }
        }
    }
}

/// Receives a direct file over a data task, writing chunks straight to a temporary file
/// so progress and cancellation both work without holding the whole video in memory.
final class DirectFileReceiver: NSObject, URLSessionDataDelegate {
    private let tempURL: URL
    private var fileHandle: FileHandle?
    private var session: URLSession?
    private var task: URLSessionDataTask?
    private var expectedLength: Int64 = -1
    private var receivedLength: Int64 = 0
    private let lock = NSLock()
    private var finished = false
    private let onProgress: (Int64, Int64?) -> Void
    private let completion: (Result<URL, Error>) -> Void

    init(tempURL: URL,
         onProgress: @escaping (Int64, Int64?) -> Void,
         completion: @escaping (Result<URL, Error>) -> Void) {
        self.tempURL = tempURL
        self.onProgress = onProgress
        self.completion = completion
        super.init()
    }

    func start(url: URL) {
        fileHandle = try? FileHandle(forWritingTo: tempURL)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 3600
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: queue)
        self.session = session
        var request = URLRequest(url: url)
        request.setValue("SnapBox/1.1", forHTTPHeaderField: "User-Agent")
        let task = session.dataTask(with: request)
        self.task = task
        task.resume()
    }

    func cancel() {
        task?.cancel()
    }

    func urlSession(_ session: URLSession,
                    dataTask: URLSessionDataTask,
                    didReceive response: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            completionHandler(.cancel)
            finish(.failure(MediaDownloadError.httpStatus(http.statusCode)))
            return
        }
        expectedLength = response.expectedContentLength
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        fileHandle?.write(data)
        receivedLength += Int64(data.count)
        onProgress(receivedLength, expectedLength > 0 ? expectedLength : nil)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error {
            if (error as NSError).code == NSURLErrorCancelled {
                finish(.failure(CancellationError()))
            } else {
                finish(.failure(error))
            }
        } else {
            let size = (try? FileManager.default.attributesOfItem(atPath: tempURL.path)[.size] as? NSNumber)?.int64Value ?? 0
            if size <= 0 {
                finish(.failure(MediaDownloadError.emptyResponse))
            } else {
                finish(.success(tempURL))
            }
        }
    }

    private func finish(_ result: Result<URL, Error>) {
        lock.lock()
        if finished {
            lock.unlock()
            return
        }
        finished = true
        lock.unlock()
        try? fileHandle?.close()
        fileHandle = nil
        session?.invalidateAndCancel()
        session = nil
        completion(result)
    }
}

/// A small, generic HLS (`.m3u8`) saver: reads the playlist, refuses encrypted or
/// DRM-protected streams, downloads the listed segments one by one and joins them
/// into a single local file that AVPlayer can preview.
enum HLSDownloader {

    static func download(url: URL,
                         onProgress: @escaping (Double, Int64, Int64?) -> Void) async throws -> DownloadedFile {
        let firstData = try await fetch(url)
        guard let firstText = text(from: firstData) else {
            throw MediaDownloadError.invalidManifest
        }

        var manifestURL = url
        var body = firstText

        if firstText.contains("#EXT-X-STREAM-INF") {
            guard let variant = pickVariant(from: firstText, base: url) else {
                throw MediaDownloadError.invalidManifest
            }
            let variantData = try await fetch(variant)
            guard let variantText = text(from: variantData) else {
                throw MediaDownloadError.invalidManifest
            }
            manifestURL = variant
            body = variantText
        }

        try Task.checkCancellation()
        try rejectEncrypted(body)

        let lines = body
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var mapURL: URL?
        var segmentURLs: [URL] = []

        for line in lines {
            if line.hasPrefix("#EXT-X-MAP") {
                if let uri = attribute("URI", in: line),
                   let resolved = URL(string: uri, relativeTo: manifestURL)?.absoluteURL {
                    mapURL = resolved
                }
            } else if !line.hasPrefix("#") {
                if let resolved = URL(string: line, relativeTo: manifestURL)?.absoluteURL {
                    segmentURLs.append(resolved)
                }
            }
        }

        guard !segmentURLs.isEmpty else {
            throw MediaDownloadError.invalidManifest
        }

        let firstExt = segmentURLs[0].pathExtension.lowercased()
        let ext: String
        if mapURL != nil || firstExt == "m4s" || firstExt == "mp4" {
            ext = "mp4"
        } else {
            ext = "ts"
        }

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("snapbox-hls-\(UUID().uuidString).\(ext)")
        FileManager.default.createFile(atPath: tempURL.path, contents: nil)
        let handle = try FileHandle(forWritingTo: tempURL)
        defer { try? handle.close() }

        var received: Int64 = 0

        if let mapURL {
            try Task.checkCancellation()
            let mapData = try await fetch(mapURL)
            try handle.write(contentsOf: mapData)
            received += Int64(mapData.count)
        }

        let totalCount = segmentURLs.count
        for (index, segment) in segmentURLs.enumerated() {
            try Task.checkCancellation()
            let data = try await fetch(segment)
            try handle.write(contentsOf: data)
            received += Int64(data.count)
            let progress = Double(index + 1) / Double(totalCount)
            onProgress(progress, received, nil)
        }

        try Task.checkCancellation()
        let size = (try? FileManager.default.attributesOfItem(atPath: tempURL.path)[.size] as? NSNumber)?.int64Value ?? 0
        guard size > 0 else { throw MediaDownloadError.emptyResponse }
        return DownloadedFile(tempURL: tempURL, fileExtension: ext)
    }

    // MARK: - Playlist helpers

    private static func fetch(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        request.setValue("SnapBox/1.1", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw MediaDownloadError.httpStatus(http.statusCode)
        }
        guard !data.isEmpty else { throw MediaDownloadError.emptyResponse }
        return data
    }

    private static func text(from data: Data) -> String? {
        String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
    }

    /// Refuses any playlist that carries a key (AES-128, SAMPLE-AES, FairPlay …).
    /// This is the compliance line: SnapBox never decrypts or bypasses DRM.
    private static func rejectEncrypted(_ body: String) throws {
        for rawLine in body.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("#EXT-X-KEY") || line.hasPrefix("#EXT-X-SESSION-KEY") {
                let method = attribute("METHOD", in: line)?.uppercased() ?? ""
                if method != "NONE" {
                    throw MediaDownloadError.encryptedContent
                }
            }
        }
    }

    private static func pickVariant(from text: String, base: URL) -> URL? {
        var candidates: [(bandwidth: Int, url: URL)] = []
        var pendingBandwidth = 0
        let lines = text
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        for line in lines {
            if line.hasPrefix("#EXT-X-STREAM-INF") {
                pendingBandwidth = Int(attribute("BANDWIDTH", in: line) ?? "") ?? 0
            } else if !line.hasPrefix("#"), let resolved = URL(string: line, relativeTo: base)?.absoluteURL {
                candidates.append((pendingBandwidth, resolved))
                pendingBandwidth = 0
            }
        }
        return candidates.max { $0.bandwidth < $1.bandwidth }?.url ?? candidates.first?.url
    }

    private static func attribute(_ name: String, in line: String) -> String? {
        guard let range = line.range(of: "\(name)=") else { return nil }
        let rest = line[range.upperBound...]
        if rest.hasPrefix("\"") {
            let afterQuote = rest.dropFirst()
            guard let end = afterQuote.firstIndex(of: "\"") else { return nil }
            return String(afterQuote[..<end])
        }
        let end = rest.firstIndex(of: ",") ?? rest.endIndex
        return String(rest[..<end])
    }
}
