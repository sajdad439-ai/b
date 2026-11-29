import SwiftUI

@main
struct SoonStoreApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .preferredColorScheme(.dark) // إجبار الوضع الداكن فقط دائماً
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
    
    // تصنيف تلقائي ذكي للتطبيقات حسب الاسم أو الوصف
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

// MARK: - مدير جلب التطبيقات من السورسات
@MainActor
class StoreViewModel: ObservableObject {
    @Published var apps: [StoreApp] = []
    @Published var isLoading = true
    @Published var statusText = "جاري جلب تطبيقات وسورسات سون ستور..."
    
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
                // أخذ التطبيقات التي تحتوي على رابط تحميل مباشر فقط
                let validApps = decoded.apps.filter { $0.downloadURL != nil && !($0.downloadURL!.isEmpty) }
                fetchedApps.append(contentsOf: validApps)
            } catch {
                print("Error loading \(repo.name): \(error)")
            }
        }
        
        // إزالة التكرار وترتيب التطبيقات
        var seen = Set<String>()
        self.apps = fetchedApps.filter { app in
            let key = app.name.lowercased()
            if seen.contains(key) { return false }
            seen.insert(key)
            return true
        }
        
        self.isLoading = false
        self.statusText = "تم جلب سورسات وتطبيقات سون ستور (\(self.apps.count) تطبيق)"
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
            
            SourcesAndNoteView(viewModel: viewModel)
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

// MARK: - تبويب 1: التطبيقات والأقسام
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
            VStack(spacing: 0) {
                // شريط الأقسام الأفقي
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
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                }
                .background(Color.black)
                
                if viewModel.isLoading {
                    Spacer()
                    ProgressView("جاري جلب التطبيقات من السورسات...")
                        .tint(.blue)
                    Spacer()
                } else if filteredApps.isEmpty {
                    Spacer()
                    VStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.largeTitle)
                            .foregroundStyle(.gray)
                        Text("لا توجد تطبيقات مطابقة")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                } else {
                    List(filteredApps) { app in
                        HStack(spacing: 12) {
                            // أيقونة التطبيق من السورس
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
                            
                            // اسم التطبيق وتفاصيله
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
                            
                            // زر التثبيت (يفتح رابط IPA في المتصفح للتنزيل المباشر)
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
                    .listStyle(.plain)
                    .refreshable {
                        await viewModel.loadAllApps()
                    }
                }
            }
            .navigationTitle("سورسات سون ستور")
            .searchable(text: $searchText, prompt: "ابحث عن تطبيق أو لعبة...")
        }
    }
}

// MARK: - تبويب 2: السورسات والملاحظة
struct SourcesAndNoteView: View {
    @ObservedObject var viewModel: StoreViewModel
    @State private var copiedURL: String? = nil
    
    var body: some View {
        NavigationStack {
            List {
                // 1. بطاقة الحالة والصورة
                Section {
                    HStack(spacing: 14) {
                        Group {
                            if let uiImage = UIImage(named: "logo.png") {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 36))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(LinearGradient(colors: [.blue, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing))
                            }
                        }
                        .frame(width: 60, height: 60)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(viewModel.statusText)
                                .font(.subheadline.bold())
                                .foregroundStyle(.green)
                            Text("المتجر يعمل تلقائياً بالوضع الداكن")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                
                // 2. ملاحظة iOSGods
                Section(header: Text("ملاحظة مهمة")) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("اكو بعض سورسات اخرى مثل iosgods ماكدرت اسحبها لان من الاساس هوه مسوي اتصال API من موقع ورابطه بتطبيق ومتجره اذا ردت تطبيقات iosgods تكدر تضغط على كلام وينقلك موقعهم")
                            .font(.subheadline)
                            .lineSpacing(4)
                        
                        if let link = URL(string: "https://app.iosgods.com") {
                            Link(destination: link) {
                                HStack {
                                    Image(systemName: "globe")
                                    Text("اضغط هنا للانتقال إلى موقع iOSGods")
                                        .fontWeight(.bold)
                                    Spacer()
                                    Image(systemName: "arrow.up.left")
                                }
                                .font(.subheadline)
                                .padding(10)
                                .background(Color.orange.opacity(0.15))
                                .foregroundStyle(.orange)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                }
                
                // 3. السورسات المتوفرة (سورس CyPwn و AppTesters فقط)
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
            .navigationTitle("السورسات والملاحظات")
        }
    }
}
