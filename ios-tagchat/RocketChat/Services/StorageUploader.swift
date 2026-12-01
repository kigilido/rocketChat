//
//  StorageUploader.swift
//  RocketChat
//
//  Direct-to-storage upload with byte-level progress reporting.
//

import Foundation

nonisolated enum StorageUploadError: LocalizedError {
    case badConfiguration
    case notAuthenticated
    case server(status: Int)

    var errorDescription: String? {
        switch self {
        case .badConfiguration: return "Storage endpoint is misconfigured."
        case .notAuthenticated: return "You need to be signed in to upload."
        case .server(let status): return "Storage rejected the upload (\(status))."
        }
    }
}

/// Uploads a file to a Supabase storage bucket while reporting how many bytes
/// have actually left the device.
///
/// The Supabase SDK's `upload` is a single opaque await with no progress
/// callback, which is fine for a short text insert but not for a photo on a
/// phone connection. Posting straight to the storage REST endpoint through
/// `URLSession` gives access to `didSendBodyData`, which is the only honest
/// source of upload progress.
nonisolated enum StorageUploader {
    /// POST `data` to `bucket/path`. `onProgress` receives 0…1 as the body is
    /// sent, and may be called from a background thread.
    static func upload(
        data: Data,
        bucket: String,
        path: String,
        contentType: String,
        accessToken: String,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws {
        guard let base = URL(string: Config.EXPO_PUBLIC_SUPABASE_URL) else {
            throw StorageUploadError.badConfiguration
        }

        let endpoint = base
            .appending(path: "storage/v1/object")
            .appending(path: bucket)
            .appending(path: path)

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(Config.EXPO_PUBLIC_SUPABASE_ANON_KEY, forHTTPHeaderField: "apikey")
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        request.setValue("3600", forHTTPHeaderField: "Cache-Control")

        let delegate = UploadProgressDelegate(onProgress: onProgress)
        let (_, response) = try await URLSession.shared.upload(
            for: request,
            from: data,
            delegate: delegate
        )

        guard let http = response as? HTTPURLResponse else {
            throw StorageUploadError.server(status: -1)
        }
        guard (200..<300).contains(http.statusCode) else {
            // Status only — the body can echo back request details, and this
            // path handles user photos.
            throw StorageUploadError.server(status: http.statusCode)
        }
    }
}

/// Forwards `URLSession` body-send callbacks as a 0…1 fraction.
nonisolated final class UploadProgressDelegate: NSObject, URLSessionTaskDelegate {
    private let onProgress: @Sendable (Double) -> Void
    private let lock = NSLock()
    private var lastReported: Double = 0

    init(onProgress: @escaping @Sendable (Double) -> Void) {
        self.onProgress = onProgress
        super.init()
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didSendBodyData bytesSent: Int64,
        totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        guard totalBytesExpectedToSend > 0 else { return }
        let fraction = min(Double(totalBytesSent) / Double(totalBytesExpectedToSend), 1)

        // Chunked sends can fire this dozens of times; only forward a visible
        // step so the UI isn't re-rendered for sub-pixel changes.
        lock.lock()
        let shouldReport = fraction >= lastReported + 0.01 || fraction >= 1
        if shouldReport { lastReported = fraction }
        lock.unlock()

        guard shouldReport else { return }
        onProgress(fraction)
    }
}
