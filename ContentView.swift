import SwiftUI
import AVKit
import Photos

struct ContentView: View {
    @StateObject private var service = TikWMService()
    @State private var link = ""
    @State private var post: TikTokPost?
    @State private var comments: [TikComment] = []
    @State private var isLoading = false
    @State private var isLoadingComments = false
    @State private var isDownloading = false
    @State private var statusMessage = ""
    @State private var showStatus = false
    @State private var selectedImageIndex = 0

    private let blue = Color(red: 0.12, green: 0.45, blue: 1.0)
    private let cyan = Color(red: 0.15, green: 0.75, blue: 1.0)

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.92, green: 0.96, blue: 1.0), .white, Color(red: 0.93, green: 0.97, blue: 1.0)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    headerView
                    pasteCard
                    if isLoading { loadingCard }
                    if let post = post { resultCard(post: post) }
                    if post != nil { commentSection }
                    footerView
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 36)
            }
        }
        .alert("TikDown", isPresented: $showStatus) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(statusMessage)
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [blue, cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 58, height: 58)
                    .shadow(color: blue.opacity(0.35), radius: 12, x: 0, y: 6)
                Image(systemName: "arrow.down.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("TikDown")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.08, green: 0.15, blue: 0.35))
                Text("Tai video, anh & anh trong binh luan TikTok")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.gray)
            }
            Spacer()
        }
    }

    // MARK: - Dan link

    private var pasteCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "link")
                    .foregroundColor(blue)
                Text("Dan link TikTok")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.08, green: 0.15, blue: 0.35))
                Spacer()
                Text("Khong logo")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(LinearGradient(colors: [blue, cyan], startPoint: .leading, endPoint: .trailing))
                    .cornerRadius(20)
            }

            TextField("https://www.tiktok.com/@.../video/...", text: $link)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(14)
                .background(Color(red: 0.95, green: 0.97, blue: 1.0))
                .cornerRadius(18)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.blue.opacity(0.15), lineWidth: 1))

            HStack(spacing: 12) {
                Button {
                    if let s = UIPasteboard.general.string, !s.isEmpty {
                        link = s.trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                } label: {
                    Label("Dan", systemImage: "doc.on.clipboard")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Color.white)
                        .foregroundColor(blue)
                        .cornerRadius(20)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.blue.opacity(0.25), lineWidth: 1))
                }
                Button {
                    link = ""
                    post = nil
                    comments = []
                } label: {
                    Label("Xoa", systemImage: "xmark.circle")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Color.white)
                        .foregroundColor(.gray)
                        .cornerRadius(20)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.gray.opacity(0.25), lineWidth: 1))
                }
            }

            Button {
                Task { await loadPost() }
            } label: {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text("Lay video / anh")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(LinearGradient(colors: [blue, cyan], startPoint: .leading, endPoint: .trailing))
                .foregroundColor(.white)
                .cornerRadius(28)
                .shadow(color: blue.opacity(0.35), radius: 14, x: 0, y: 8)
            }
            .disabled(link.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
            .opacity(link.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1)

            Text("Ho tro: video thuong, video slideshow anh, link rut gon vt.tiktok.com")
                .font(.system(size: 12, design: .rounded))
                .foregroundColor(.gray)
        }
        .padding(18)
        .background(.white)
        .cornerRadius(28)
        .shadow(color: .black.opacity(0.07), radius: 18, x: 0, y: 8)
    }

    private var loadingCard: some View {
        HStack(spacing: 12) {
            ProgressView()
            Text("Dang lay thong tin tu TikTok...")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(.white)
        .cornerRadius(24)
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 6)
    }

    // MARK: - Ket qua

    private func resultCard(post: TikTokPost) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Tac gia
            HStack(spacing: 12) {
                AsyncImage(url: URL(string: post.authorAvatar)) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Circle().fill(Color.blue.opacity(0.15))
                }
                .frame(width: 46, height: 46)
                .clipShape(Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(post.authorName.isEmpty ? "TikTok" : post.authorName)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Text(post.isPhoto ? "Bai dang anh  •  \(post.images.count) anh" : "Video  •  khong logo")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundColor(.gray)
                }
                Spacer()
            }

            if !post.title.isEmpty {
                Text(post.title)
                    .font(.system(size: 15, design: .rounded))
                    .lineLimit(3)
            }

            // Xem truoc
            if post.isPhoto {
                TabView(selection: $selectedImageIndex) {
                    ForEach(Array(post.images.enumerated()), id: \.offset) { idx, urlString in
                        AsyncImage(url: URL(string: urlString)) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            RoundedRectangle(cornerRadius: 24).fill(Color.blue.opacity(0.08))
                                .overlay(ProgressView())
                        }
                        .tag(idx)
                    }
                }
                .tabViewStyle(.page)
                .frame(height: 420)
                .cornerRadius(24)
                .clipped()
                Text("Anh \(selectedImageIndex + 1)/\(post.images.count)  •  vuot ngang de xem cac anh")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundColor(.gray)
            } else if let videoURL = URL(string: post.bestVideoURL) {
                VideoPlayer(player: AVPlayer(url: videoURL))
                    .frame(height: 420)
                    .cornerRadius(24)
                    .clipped()
            } else {
                AsyncImage(url: URL(string: post.cover)) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    RoundedRectangle(cornerRadius: 24).fill(Color.blue.opacity(0.08))
                }
                .frame(height: 320)
                .cornerRadius(24)
                .clipped()
            }

            // Nut tai
            VStack(spacing: 12) {
                if post.isPhoto {
                    downloadButton(title: "Tai tat ca \(post.images.count) anh", icon: "photo.on.rectangle.angled", isPrimary: true) {
                        Task { await downloadAllImages(post: post) }
                    }
                    downloadButton(title: "Tai anh dang xem (\(selectedImageIndex + 1))", icon: "photo", isPrimary: false) {
                        Task { await downloadOneImage(post: post) }
                    }
                } else {
                    downloadButton(title: "Tai video khong logo", icon: "play.circle.fill", isPrimary: true) {
                        Task { await downloadVideo(urlString: post.bestVideoURL) }
                    }
                    if !post.hdplay.isEmpty && post.hdplay != post.play {
                        downloadButton(title: "Tai video HD khong logo", icon: "play.circle", isPrimary: false) {
                            Task { await downloadVideo(urlString: post.hdplay) }
                        }
                    }
                }
                if !post.musicURL.isEmpty {
                    downloadButton(title: "Tai nhac nen (mp3)", icon: "music.note", isPrimary: false) {
                        Task { await downloadVideo(urlString: post.musicURL) }
                    }
                }
            }
            .disabled(isDownloading)
            .opacity(isDownloading ? 0.6 : 1)

            if isDownloading {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Dang tai & luu vao Anh...")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.gray)
                }
            }
        }
        .padding(18)
        .background(.white)
        .cornerRadius(28)
        .shadow(color: .black.opacity(0.07), radius: 18, x: 0, y: 8)
    }

    private func downloadButton(title: String, icon: String, isPrimary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(isPrimary ? LinearGradient(colors: [blue, cyan], startPoint: .leading, endPoint: .trailing) : LinearGradient(colors: [Color(red: 0.93, green: 0.96, blue: 1.0), Color(red: 0.93, green: 0.96, blue: 1.0)], startPoint: .leading, endPoint: .trailing))
            .foregroundColor(isPrimary ? .white : blue)
            .cornerRadius(26)
            .shadow(color: isPrimary ? blue.opacity(0.3) : .clear, radius: 10, x: 0, y: 6)
        }
    }

    // MARK: - Binh luan (anh trong binh luan)

    private var commentSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "text.bubble.fill")
                    .foregroundColor(blue)
                Text("Anh trong binh luan")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.08, green: 0.15, blue: 0.35))
                Spacer()
            }
            Text("Bam nut duoi de load binh luan cua video nay. Binh luan nao co anh / sticker thi se hien anh nho, bam Luu de tai anh do ve may.")
                .font(.system(size: 13, design: .rounded))
                .foregroundColor(.gray)

            Button {
                Task { await loadComments() }
            } label: {
                HStack {
                    Image(systemName: "arrow.down.to.line")
                    Text(isLoadingComments ? "Dang load binh luan..." : "Load binh luan")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.white)
                .foregroundColor(blue)
                .cornerRadius(26)
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.blue.opacity(0.25), lineWidth: 1))
            }
            .disabled(isLoadingComments)

            if !comments.isEmpty {
                ForEach(comments) { cmt in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            AsyncImage(url: URL(string: cmt.avatar)) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Circle().fill(Color.blue.opacity(0.15))
                            }
                            .frame(width: 38, height: 38)
                            .clipShape(Circle())
                            VStack(alignment: .leading, spacing: 1) {
                                Text(cmt.userName.isEmpty ? "Nguoi dung" : cmt.userName)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                Label("\(cmt.likes)", systemImage: "heart.fill")
                                    .font(.system(size: 12, design: .rounded))
                                    .foregroundColor(.gray)
                            }
                            Spacer()
                            if !cmt.imageURLs.isEmpty {
                                Text("\(cmt.imageURLs.count) anh")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(Color.orange)
                                    .cornerRadius(20)
                            }
                        }
                        if !cmt.text.isEmpty {
                            Text(cmt.text)
                                .font(.system(size: 14, design: .rounded))
                        }
                        if !cmt.imageURLs.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(Array(cmt.imageURLs.enumerated()), id: \.offset) { _, imgURL in
                                        VStack(spacing: 6) {
                                            AsyncImage(url: URL(string: imgURL)) { image in
                                                image.resizable().scaledToFill()
                                            } placeholder: {
                                                RoundedRectangle(cornerRadius: 16).fill(Color.blue.opacity(0.08))
                                            }
                                            .frame(width: 110, height: 110)
                                            .cornerRadius(16)
                                            .clipped()
                                            Button {
                                                Task { await downloadImageOnly(urlString: imgURL) }
                                            } label: {
                                                Label("Luu anh", systemImage: "square.and.arrow.down")
                                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 7)
                                                    .background(blue)
                                                    .foregroundColor(.white)
                                                    .cornerRadius(20)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(Color(red: 0.96, green: 0.98, blue: 1.0))
                    .cornerRadius(22)
                }
            } else if !isLoadingComments {
                Text("Chua co binh luan nao duoc load. Luu y: khong phai video nao TikTok cung tra ve anh trong binh luan — neu binh luan chi co chu thi se khong co anh de tai.")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundColor(.gray)
            }
        }
        .padding(18)
        .background(.white)
        .cornerRadius(28)
        .shadow(color: .black.opacity(0.07), radius: 18, x: 0, y: 8)
    }

    private var footerView: some View {
        Text("TikDown luu truc tiep vao Thu vien Anh cua em.\nVideo tai ve la ban khong logo (qua TikWM).")
            .font(.system(size: 12, design: .rounded))
            .foregroundColor(.gray)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    // MARK: - Actions

    private func show(_ message: String) {
        statusMessage = message
        showStatus = true
    }

    private func loadPost() async {
        isLoading = true
        post = nil
        comments = []
        selectedImageIndex = 0
        do {
            let p = try await service.fetchPost(urlString: link)
            post = p
            if p.bestVideoURL.isEmpty && p.images.isEmpty {
                show("Lay duoc thong tin nhung khong co link video/anh. Thu link khac nhe.")
            }
        } catch {
            show(error.localizedDescription)
        }
        isLoading = false
    }

    private func loadComments() async {
        guard let post = post else { return }
        isLoadingComments = true
        do {
            let awemeID = post.id.isEmpty ? (await service.resolveAwemeID(from: link) ?? "") : post.id
            guard !awemeID.isEmpty else {
                show("Khong lay duoc ID video de load binh luan.")
                isLoadingComments = false
                return
            }
            comments = try await service.fetchComments(awemeID: awemeID)
            if comments.isEmpty {
                show("Khong load duoc binh luan (video co the tat binh luan hoac TikWM chan).")
            }
        } catch {
            show("Khong load duoc binh luan: \(error.localizedDescription)")
        }
        isLoadingComments = false
    }

    private func downloadVideo(urlString: String) async {
        isDownloading = true
        do {
            try await service.saveVideo(from: urlString)
            show("Da luu video vao Thu vien Anh roi em.")
        } catch {
            show("Tai video loi: \(error.localizedDescription)")
        }
        isDownloading = false
    }

    private func downloadOneImage(post: TikTokPost) async {
        guard selectedImageIndex < post.images.count else { return }
        await downloadImageOnly(urlString: post.images[selectedImageIndex])
    }

    private func downloadImageOnly(urlString: String) async {
        isDownloading = true
        do {
            try await service.saveImage(from: urlString)
            show("Da luu anh vao Thu vien Anh roi em.")
        } catch {
            show("Tai anh loi: \(error.localizedDescription)")
        }
        isDownloading = false
    }

    private func downloadAllImages(post: TikTokPost) async {
        isDownloading = true
        do {
            let n = try await service.saveImages(post.images)
            show("Da luu \(n) anh vao Thu vien Anh roi em.")
        } catch {
            show("Tai anh loi: \(error.localizedDescription)")
        }
        isDownloading = false
    }
}

#Preview {
    ContentView()
}
