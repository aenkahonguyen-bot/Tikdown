# TikDown — App iOS tải TikTok (video, ảnh, ảnh trong bình luận)

App SwiftUI, UI bo tròn mịn, gradient xanh dương – trắng.
Bundle ID: `com.hoang.tikdown` | iOS 16.0 trở lên | Xcode 16

## Tính năng
1. **Dán link TikTok** → nút Dán (lấy từ clipboard) hoặc gõ tay.
   Hỗ trợ link dài `tiktok.com/@.../video/...`, link ảnh `/photo/...`,
   và link rút gọn `vt.tiktok.com/...`.
2. **Tải video không logo** — qua API miễn phí TikWM (giống Shortcut TikTok
   không logo của em). Có nút HD nếu TikWM trả về link HD, và nút tải nhạc nền.
3. **Tải ảnh slideshow** — bài đăng ảnh sẽ hiện carousel vuốt ngang,
   nút "Tải tất cả ảnh" hoặc "Tải ảnh đang xem". Ảnh lưu thẳng vào Thư viện Ảnh.
4. **Ảnh trong bình luận** — sau khi lấy được video, bấm "Load bình luận",
   app gọi TikWM `/api/comment/list`, liệt kê bình luận kèm avatar, tên,
   lượt thích. Bình luận nào có ảnh / sticker thì hiện ảnh nhỏ + nút "Lưu ảnh".
   Lưu ý thật: không phải video nào TikTok cũng trả về ảnh trong bình luận —
   nếu bình luận chỉ có chữ thì sẽ không có ảnh để tải. App quét đệ quy
   mọi URL ảnh trong dữ liệu bình luận để bắt được ảnh/sticker nếu có.

File lưu trực tiếp vào Thư viện Ảnh (Photos), lần đầu mở app sẽ hỏi quyền
"Thêm vào Ảnh" — bấm Cho phép.

## Cách build IPA bằng GitHub (giống SignGboard, không cần Mac)
1. Tạo repo mới trên GitHub (ví dụ `TikDown`), **đừng bật Auto-Sync
   trong Working Copy** nếu up bằng điện thoại.
2. Up **toàn bộ nội dung trong thư mục `TikDown/`** này lên repo, giữ đúng
   cấu trúc thư mục:
   - `TikDown.xcodeproj/project.pbxproj`
   - `TikDown.xcodeproj/xcshareddata/xcschemes/TikDown.xcscheme`
   - `TikDown/TikDownApp.swift`, `ContentView.swift`, `TikWMService.swift`
   - `TikDown/Info.plist`
   - `TikDown/Assets.xcassets/...` (đã có đủ icon)
   - `.github/workflows/build-ipa.yml`
   Không up phẳng hết file ra ngoài root — workflow tìm file theo đúng
   đường dẫn trên.
3. Vào tab **Actions** → chọn **Build TikDown IPA** → **Run workflow**.
4. Chờ build xong, tải artifact **TikDown-unsigned-ipa** về → được file
   `TikDown-unsigned.ipa` (chưa ký).
5. Ký bằng **ESign / SideStore / SignDev** bằng chứng chỉ của em rồi cài
   lên iPhone như mọi IPA khác.

## Cấu trúc code
- `TikDownApp.swift` — điểm vào app (SwiftUI `@main`).
- `ContentView.swift` — toàn bộ giao diện: header, ô dán link, xem trước
  video/ảnh, nút tải, mục bình luận. Bo tròn 20–28pt, bóng mềm, gradient xanh.
- `TikWMService.swift` — gọi TikWM (`/api/?url=...` và `/api/comment/list`),
  giải link rút gọn để lấy aweme_id, tải file và lưu vào Photos bằng
  `PHPhotoLibrary` (`PHAssetCreationRequest`).

## Giới hạn đã biết
- TikWM là API miễn phí, thỉnh thoảng chậm / lỗi — bấm lại sau vài giây.
- Ảnh trong bình luận phụ thuộc TikTok có trả dữ liệu đó qua TikWM hay không.
- IPA build ra chưa ký, phải ký lại mới cài được.
