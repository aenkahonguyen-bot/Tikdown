import Foundation
import Photos
import UIKit

// MARK: - Model

struct TikTokPost: Identifiable {
    let id: String
    let title: String
    let authorName: String
    let authorAvatar: String
    let cover: String
    let play: String        // video khong logo
    let hdplay: String      // video HD khong logo (neu co)
    let wmplay: String      // video co logo (du phong)
    let images: [String]    // anh slideshow (neu la bai dang anh)
    let musicURL: String
    let duration: Int

    var isPhoto: Bool { !images.isEmpty }
    var bestVideoURL: String { !play.isEmpty ? play : (!hdplay.isEmpty ? hdplay : wmplay) }
}

struct TikComment: Identifiable {
    let id: String
    let userName: String
    let avatar: String
    let text: String
    let likes: Int
    let imageURLs: [String]   // anh / sticker trong binh luan (neu co)
}

// MARK: - Service (dung API mien phi TikWM, giong Shortcut TikTok khong logo cua em)

final class TikWMService: ObservableObject {

    // Lay aweme_id tu link TikTok (ca link rut gon vt.tiktok.com)
    func resolveAwemeID(from urlString: String) async -> String? {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        // Tim truc tiep /video/123... hoac /photo/123...
        if let id = firstMatch(in: trimmed, pattern: "/(?:video|photo)/(\\d+)") {
            return id
        }
        guard let url = URL(string: trimmed) else { return nil }
        do {
            let (_, response) = try await URLSession.shared.data(from: url)
            if let finalURL = response.url?.absoluteString,
               let id = firstMatch(in: finalURL, pattern: "/(?:video|photo)/(\\d+)") {
                return id
            }
        } catch {
            // Link rut gon khong mo duoc thi van thu goi TikWM truc tiep o duoi
        }
        return nil
    }

    func fetchPost(urlString: String) async throws -> TikTokPost {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.contains("tiktok.com") || trimmed.contains("vt.tiktok") || trimmed.contains("tiktok") else {
            throw NSError(domain: "TikDown", code: 1, userInfo: [NSLocalizedDescriptionKey: "Link khong phai TikTok. Em dan link video / anh TikTok nhe."])
        }
        guard let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://www.tikwm.com/api/?url=\(encoded)") else {
            throw NSError(domain: "TikDown", code: 2, userInfo: [NSLocalizedDescriptionKey: "Link khong hop le."])
        }
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
        let (data, _) = try await URLSession.shared.data(for: request)
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let d = json["data"] as? [String: Any] else {
            throw NSError(domain: "TikDown", code: 3, userInfo: [NSLocalizedDescriptionKey: "TikWM khong tra ve du lieu. Thu lai sau vai giay nhe."])
        }
        let author = d["author"] as? [String: Any] ?? [:]
        let music = d["music_info"] as? [String: Any] ?? [:]
        var images: [String] = []
        if let arr = d["images"] as? [String] { images = arr }
        else if let arr = d["images"] as? [[String: Any]] {
            images = arr.compactMap { $0["url"] as? String ?? $0["image"] as? String }
        }
        return TikTokPost(
            id: stringValue(d["id"]) ,
            title: stringValue(d["title"]),
            authorName: stringValue(author["nickname"]).isEmpty ? stringValue(author["unique_id"]) : stringValue(author["nickname"]),
            authorAvatar: stringValue(author["avatar"]),
            cover: stringValue(d["cover"]),
            play: stringValue(d["play"]),
            hdplay: stringValue(d["hdplay"]),
            wmplay: stringValue(d["wmplay"]),
            images: images,
            musicURL: stringValue(music["play"]),
            duration: (d["duration"] as? Int) ?? 0
        )
    }

    // Binh luan: TikWM /api/comment/list — quet ca anh/sticker nam trong binh luan
    func fetchComments(awemeID: String, count: Int = 30) async throws -> [TikComment] {
        guard let url = URL(string: "https://www.tikwm.com/api/comment/list?aweme_id=\(awemeID)&count=\(count)&cursor=0") else {
            return []
        }
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
        let (data, _) = try await URLSession.shared.data(for: request)
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let d = json["data"] as? [String: Any],
              let list = d["comments"] as? [[String: Any]] else {
            return []
        }
        var out: [TikComment] = []
        for (index, c) in list.enumerated() {
            let user = c["user"] as? [String: Any] ?? [:]
            let avatar = stringValue(user["avatar"])
            // Quet de quy moi URL anh trong object binh luan, tru avatar
            var imgs = extractImageURLs(c).filter { $0 != avatar }
            // Loai bo anh dai dien / anh nho cua user neu lan vao
            imgs = Array(Set(imgs))
            out.append(TikComment(
                id: stringValue(c["cid"]).isEmpty ? "cmt-\(index)" : stringValue(c["cid"]),
                userName: stringValue(user["nickname"]).isEmpty ? stringValue(user["unique_id"]) : stringValue(user["nickname"]),
                avatar: avatar,
                text: stringValue(c["text"]),
                likes: (c["digg_count"] as? Int) ?? 0,
                imageURLs: imgs
            ))
        }
        return out
    }

    // MARK: - Luu vao Anh (Photos)

    func saveVideo(from urlString: String) async throws {
        let local = try await downloadTempFile(from: urlString, ext: "mp4")
        try await saveToPhotos(localURL: local, isVideo: true)
    }

    func saveImage(from urlString: String) async throws {
        let local = try await downloadTempFile(from: urlString, ext: "jpg")
        try await saveToPhotos(localURL: local, isVideo: false)
    }

    func saveImages(_ urls: [String]) async throws -> Int {
        var done = 0
        for u in urls {
            try await saveImage(from: u)
            done += 1
        }
        return done
    }

    // MARK: - Helper

    private func downloadTempFile(from urlString: String, ext: String) async throws -> URL {
        guard let url = URL(string: urlString) else {
            throw NSError(domain: "TikDown", code: 4, userInfo: [NSLocalizedDescriptionKey: "Khong co link file de tai."])
        }
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
        let (tempURL, _) = try await URLSession.shared.download(for: request)
        let dest = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "." + ext)
        try? FileManager.default.removeItem(at: dest)
        try FileManager.default.moveItem(at: tempURL, to: dest)
        return dest
    }

    private func saveToPhotos(localURL: URL, isVideo: Bool) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw NSError(domain: "TikDown", code: 5, userInfo: [NSLocalizedDescriptionKey: "Em cap quyen luu Anh cho app trong Cai dat > TikDown > Anh nhe."])
        }
        try await PHPhotoLibrary.shared().performChanges {
            let req = PHAssetCreationRequest.forAsset()
            if isVideo {
                req.addResource(with: .video, fileURL: localURL, options: nil)
            } else {
                req.addResource(with: .photo, fileURL: localURL, options: nil)
            }
        }
    }

    private func stringValue(_ v: Any?) -> String {
        if let s = v as? String { return s }
        if let n = v as? NSNumber { return n.stringValue }
        return ""
    }

    private func firstMatch(in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              m.numberOfRanges > 1,
              let r = Range(m.range(at: 1), in: text) else { return nil }
        return String(text[r])
    }

    // Quet de quy: tim moi chuoi URL anh trong JSON (dung cho anh trong binh luan)
    private func extractImageURLs(_ obj: Any) -> [String] {
        var found: [String] = []
        if let s = obj as? String {
            let lower = s.lowercased()
            if s.hasPrefix("http") && (lower.contains(".jpg") || lower.contains(".jpeg") || lower.contains(".png") || lower.contains(".webp")) {
                // Chi lay anh noi dung, bo qua avatar nho (co chu avatar trong link)
                if !lower.contains("avatar") {
                    found.append(s)
                }
            }
        } else if let dict = obj as? [String: Any] {
            for (key, value) in dict where key != "avatar" && key != "avatar_thumb" {
                found += extractImageURLs(value)
            }
        } else if let arr = obj as? [Any] {
            for v in arr { found += extractImageURLs(v) }
        }
        return found
    }
}
