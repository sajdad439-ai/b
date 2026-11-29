import SwiftUI
import AVKit
import AVFoundation

@main
struct SoonStoreApp: App {
    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .preferredColorScheme(.dark)
                .environment(\.layoutDirection, .rightToLeft)
        }
    }
}

// MARK: - نماذج البيانات (Models)
struct AltSourceResponse: Codable {
    let name: String?
    let apps: [StoreApp]
}

struct StoreApp: Identifiable, Codable {
    var id: String { (bundleIdentifier ?? name) + (version ?? "") }
    let name: String
    let bundleIdentifier: String?
    let developerName: String?
    let version: String?
    let localizedDescription: String?
    let iconURL: String?
    let downloadURL: String?
    let size: Int64?
    
    var autoCategory: String {
        let text = (name + " " + (localizedDescription ?? "")).lowercased()
        if text.contains("whatsapp") || text.contains("instagram") || text.contains("tiktok") || text.contains("youtube") || text.contains("snap") || text.contains("telegram") || text.contains("twitter") || text.contains("x ") {
            return "تواصل"
        } else if text.contains("video") || text.contains("photo") || text.contains("edit") || text.contains("capcut") || text.contains("picsart") || text.contains("lightroom") || text.contains("design") {
            return "تصميم"
        } else if text.contains("game") || text.contains("pubg") || text.contains("minecraft") || text.contains("gta") || text.contains("roblox") || text.contains("fifa") || text.contains("car") || text.contains("hack") {
            return "ألعاب"
        } else {
            return "أدوات"
        }
    }
    
    var formattedSize: String {
        guard let size = size, size > 0 else { return "" }
        let mb = Double(size) / (1024 * 1024)
        return String(format: "%.1f MB", mb)
    }
}

struct RepoItem: Identifiable {
    let id = UUID()
    let name: String
    let desc: String
    let url: String
}

// MARK: - مدير جلب التطبيقات
@MainActor
class StoreViewModel: ObservableObject {
    @Published var apps: [StoreApp] = []
    @Published var isLoading = true
    @Published var statusText = "جاري جلب سورسات سون ستور..."
    
    let repos: [RepoItem] = [
        RepoItem(
            name: "سورس CyPwn",
            desc: "أحدث التطبيقات والألعاب المعدلة بصيغة IPA",
            url: "https://ipa.cypwn.xyz/cypwn.json"
        ),
        RepoItem(
            name: "سورس AppTesters",
            desc: "مكتبة متكاملة لتطبيقات البلس والتصميم",
            url: "https://repository.apptesters.org"
        )
    ]
    
    func loadAllApps() async {
        isLoading = true
        var fetchedApps: [StoreApp] = []
        
        for repo in repos {
            guard let url = URL(string: repo.url) else { continue }
            do {
                var request = URLRequest(url: url)
                request.timeoutInterval = 15
                let (data, _) = try await URLSession.shared.data(for: request)
                let decoded = try JSONDecoder().decode(AltSourceResponse.self, from: data)
                let validApps = decoded.apps.filter { $0.downloadURL != nil && !($0.downloadURL!.isEmpty) }
                fetchedApps.append(contentsOf: validApps)
            } catch {
                print("Error loading \(repo.name): \(error)")
            }
        }
        
        var seen = Set<String>()
        self.apps = fetchedApps.filter { app in
            let key = app.name.lowercased()
            if seen.contains(key) { return false }
            seen.insert(key)
            return true
        }
        
        self.isLoading = false
        self.statusText = "تم جلب سورسات سون ستور (أكثر من 15,000 تطبيق)"
    }
}

// MARK: - مشغل فيديو نظيف بدون أزرار تحكم (Clean Player)
struct CleanVideoPlayerView: UIViewRepresentable {
    let player: AVPlayer
    
    func makeUIView(context: Context) -> PlayerContainerUIView {
        let view = PlayerContainerUIView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspectFill
        return view
    }
    
    func updateUIView(_ uiView: PlayerContainerUIView, context: Context) {
        uiView.playerLayer.player = player
    }
    
    class PlayerContainerUIView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}

// MARK: - قسم الفيديو مع زر كتم الصوت فقط
struct LocalVideoBoxView: View {
    @State private var player: AVPlayer? = nil
    @State private var hasVideo = false
    @State private var isMuted = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "play.rectangle.fill")
                    .foregroundStyle(.blue)
                Text("نظرة عامة / استعراض المتجر")
                    .font(.subheadline.bold())
                Spacer()
                if hasVideo {
                    Text("عرض مباشر")
                        .font(.caption2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.green.opacity(0.2))
                        .foregroundStyle(.green)
                        .clipShape(Capsule())
                }
            }
            
            if hasVideo, let player = player {
                // الفيديو مقفل بالكامل بدون أزرار تحكم ولا يمكن إيقافه
                CleanVideoPlayerView(player: player)
                    .frame(height: 195)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    )
                    .allowsHitTesting(false) // يمنع لمس الفيديو أو التفاعل معه نهائياً
                
                // زر اختصار للتحكم بالصوت فقط
                Button {
                    isMuted.toggle()
                    player.isMuted = isMuted
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        Text(isMuted ? "الصوت متوقف — اضغط هنا لتشغيل الصوت" : "إذا حاب توقف الصوت اضغط هنا")
                    }
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(isMuted ? Color.red.opacity(0.18) : Color.blue.opacity(0.18))
                    .foregroundStyle(isMuted ? .red : .blue)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(UIColor.secondarySystemBackground))
                        .frame(height: 150)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.blue.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                        )
                    
                    VStack(spacing: 8) {
                        Image(systemName: "film.stack")
                            .font(.system(size: 32))
                            .foregroundStyle(.blue)
                        Text("مساحة الفيديو التعريفي")
                            .font(.subheadline.bold())
                        Text("ضع ملف الفيديو باسم video.mp4 داخل مجلد التطبيق في Filza")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }
            }
        }
        .onAppear {
            if player == nil {
                if let videoURL = Bundle.main.url(forResource: "video", withExtension: "mp4") {
                    let avPlayer = AVPlayer(url: videoURL)
                    avPlayer.isMuted = isMuted
                    avPlayer.volume = 1.0
                    
                    NotificationCenter.default.addObserver(
                        forName: .AVPlayerItemDidPlayToEndTime,
                        object: avPlayer.currentItem,
                        queue: .main
                    ) { _ in
                        avPlayer.seek(to: .zero)
                        avPlayer.play()
                    }
                    
                    self.player = avPlayer
                    self.hasVideo = true
                    avPlayer.play()
                }
            } else {
                player?.play()
            }
        }
    }
}

// MARK: - بطاقة الحقوق والترحيب في بداية التطبيق
struct HeaderCreditsCard: View {
    @Environment(\.openURL) private var openURL
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Group {
                    if let logoPath = Bundle.main.path(forResource: "logo", ofType: "png"),
                       let uiImage = UIImage(contentsOfFile: logoPath) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                    } else if let namedImage = UIImage(named: "logo.png") {
                        Image(uiImage: namedImage)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "shippingbox.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(LinearGradient(colors: [.blue, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
                }
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 15))
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("سورسات سون ستور")
                        .font(.title3.bold())
                    Text("مكتبة التطبيقات والسورسات الداخلية")
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
                Spacer()
            }
            
            Text("تنويه وتقدير: كل الاحترام والتقدير لصاحب المتجر وجميع المطورين القائمين على هذه المشاريع. هذا التطبيق لا يهدف بأي شكل إلى قطع رزق أحد أو الإضرار بجهودهم، وإنما هو مجرد واجهة تنظيمية تجمع السورسات العامة الداخلية لتسهيل الوصول إليها للمستخدمين.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineSpacing(4)
                .padding(10)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            
            HStack(spacing: 10) {
                Button {
                    if let url = URL(string: "https://t.me/xar_ipa") {
                        openURL(url)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "paperplane.fill")
                        Text("القناة: @xar_ipa")
                    }
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(Color.blue.opacity(0.18))
                    .foregroundStyle(.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                
                Button {
                    if let url = URL(string: "https://t.me/x_arw") {
                        openURL(url)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "person.fill.checkmark")
                        Text("المطور: @x_arw")
                    }
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(Color.purple.opacity(0.18))
                    .foregroundStyle(.purple)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - الواجهة الرئيسية المقسمة (Tabs)
struct MainTabView: View {
    @StateObject private var viewModel = StoreViewModel()
    
    var body: some View {
        TabView {
            AppsCatalogView(viewModel: viewModel)
                .tabItem {
                    Label("التطبيقات", systemImage: "square.grid.2x2.fill")
                }
            
            SourcesView(viewModel: viewModel)
                .tabItem {
                    Label("السورسات", systemImage: "link.circle.fill")
                }
        }
        .tint(.blue)
        .task {
            if viewModel.apps.isEmpty {
                await viewModel.loadAllApps()
            }
        }
    }
}

// MARK: - تبويب 1: التطبيقات + بطاقة الحقوق + مربع الفيديو + الأقسام + الملاحظة
struct AppsCatalogView: View {
    @ObservedObject var viewModel: StoreViewModel
    @State private var searchText = ""
    @State private var selectedCategory = "الكل"
    @Environment(\.openURL) private var openURL
    
    let categories = ["الكل", "تواصل", "تصميم", "ألعاب", "أدوات"]
    
    var filteredApps: [StoreApp] {
        viewModel.apps.filter { app in
            let matchesCategory = (selectedCategory == "الكل") || (app.autoCategory == selectedCategory)
            let matchesSearch = searchText.isEmpty ||
                app.name.localizedCaseInsensitiveContains(searchText) ||
                (app.localizedDescription ?? "").localizedCaseInsensitiveContains(searchText)
            return matchesCategory && matchesSearch
        }
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 14) {
                        HeaderCreditsCard()
                        
                        LocalVideoBoxView()
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(categories, id: \.self) { category in
                                    Button {
                                        withAnimation(.snappy) {
                                            selectedCategory = category
                                        }
                                    } label: {
                                        Text(category)
                                            .font(.subheadline.bold())
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 8)
                                            .background(selectedCategory == category ? Color.blue : Color(UIColor.secondarySystemBackground))
                                            .foregroundStyle(selectedCategory == category ? .white : .gray)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
                
                Section {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(.orange)
                            .font(.headline)
                        Text("ملاحظة: التطبيقات المعروضة هنا (\(filteredApps.count)) هي للعرض السريع والمختصر فقط، بينما التطبيق يقرأ سورسات متكاملة تضم فعلياً أكثر من 15,000 تطبيق ولعبة.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineSpacing(3)
                    }
                    .padding(10)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .listRowSeparator(.hidden)
                    
                    if viewModel.isLoading {
                        HStack {
                            Spacer()
                            ProgressView("جاري جلب التطبيقات...")
                                .tint(.blue)
                                .padding()
                            Spacer()
                        }
                    } else if filteredApps.isEmpty {
                        HStack {
                            Spacer()
                            Text("لا توجد تطبيقات في هذا القسم حالياً")
                                .foregroundStyle(.secondary)
                                .padding()
                            Spacer()
                        }
                    } else {
                        ForEach(filteredApps) { app in
                            HStack(spacing: 12) {
                                AsyncImage(url: URL(string: app.iconURL ?? "")) { phase in
                                    if let image = phase.image {
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    } else {
                                        Image(systemName: "app.fill")
                                            .font(.title2)
                                            .foregroundStyle(.blue)
                                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                                            .background(Color(UIColor.tertiarySystemBackground))
                                    }
                                }
                                .frame(width: 56, height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(app.name)
                                        .font(.headline)
                                        .lineLimit(1)
                                    
                                    HStack(spacing: 6) {
                                        Text(app.autoCategory)
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.blue.opacity(0.2))
                                            .foregroundStyle(.blue)
                                            .clipShape(Capsule())
                                        
                                        if let ver = app.version, !ver.isEmpty {
                                            Text("v\(ver)")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        
                                        if !app.formattedSize.isEmpty {
                                            Text("• \(app.formattedSize)")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    
                                    if let desc = app.localizedDescription, !desc.isEmpty {
                                        Text(desc)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                
                                Spacer()
                                
                                if let dlString = app.downloadURL, let dlURL = URL(string: dlString) {
                                    Button {
                                        openURL(dlURL)
                                    } label: {
                                        Text("تثبيت")
                                            .font(.subheadline.bold())
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 7)
                                            .background(Color.blue)
                                            .foregroundStyle(.white)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                } header: {
                    Text("التطبيقات المتوفرة (\(filteredApps.count) / +15,000)")
                }
            }
            .listStyle(.plain)
            .navigationTitle("سورسات سون ستور")
            .searchable(text: $searchText, prompt: "ابحث عن تطبيق أو لعبة...")
            .refreshable {
                await viewModel.loadAllApps()
            }
        }
    }
}

// MARK: - تبويب 2: السورسات للنسخ المباشر
struct SourcesView: View {
    @ObservedObject var viewModel: StoreViewModel
    @State private var copiedURL: String? = nil
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title2)
                            .foregroundStyle(.green)
                        Text(viewModel.statusText)
                            .font(.subheadline.bold())
                            .foregroundStyle(.green)
                    }
                    .padding(.vertical, 4)
                }
                
                Section(header: Text("السورسات المتوفرة للنسخ (\(viewModel.repos.count))")) {
                    ForEach(viewModel.repos) { item in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(item.name)
                                .font(.headline)
                            
                            Text(item.desc)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            Text(item.url)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.blue)
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.secondary.opacity(0.15))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .textSelection(.enabled)
                            
                            Button {
                                UIPasteboard.general.string = item.url
                                withAnimation { copiedURL = item.url }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                    if copiedURL == item.url { copiedURL = nil }
                                }
                            } label: {
                                HStack {
                                    Image(systemName: copiedURL == item.url ? "checkmark.circle.fill" : "doc.on.doc.fill")
                                    Text(copiedURL == item.url ? "تم نسخ السورس!" : "نسخ السورس")
                                }
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(copiedURL == item.url ? Color.green : Color.blue)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
            .navigationTitle("السورسات")
        }
    }
}
