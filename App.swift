import SwiftUI

@main
struct SoonStoreApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct RepoSource: Identifiable {
    let id = UUID()
    let name: String
    let desc: String
    let url: String
}

struct ContentView: View {
    @State private var copiedURL: String? = nil
    
    // السورسات الثلاثة الظاهرة للنسخ
    let sources: [RepoSource] = [
        RepoSource(
            name: "سورس CyPwn",
            desc: "أحدث التطبيقات والألعاب المعدلة بصيغة IPA",
            url: "https://ipa.cypwn.xyz/cypwn.json"
        ),
        RepoSource(
            name: "سورس AppTesters",
            desc: "مكتبة متكاملة لتطبيقات البلس والتصميم",
            url: "https://repository.apptesters.org"
        ),
        RepoSource(
            name: "سورس سون ستور",
            desc: "السورس الثالث المخصص لمتجر سون ستور",
            url: "https://soonstor.com/repo.json"
        )
    ]
    
    var body: some View {
        NavigationStack {
            List {
                // 1. رسالة الجلب + مكان الصورة
                Section {
                    HStack(spacing: 14) {
                        // مكان الصورة (تقدر تغيرها لاحقاً من فيلزا باسم logo.png داخل مجلد التطبيق)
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
                            Text("تم جلب سورسات سون ستور")
                                .font(.headline)
                                .foregroundStyle(.green)
                            Text("جاهزة للنسخ المباشر في متاجر التوقيع")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                
                // 2. ملاحظة iOSGods مع رابط قابل للضغط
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
                
                // 3. السورسات الثلاثة للنسخ
                Section(header: Text("السورسات المتوفرة (\(sources.count))")) {
                    ForEach(sources) { item in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(item.name)
                                .font(.headline)
                            
                            Text(item.desc)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            // رابط السورس ظاهر بوضوح
                            Text(item.url)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.blue)
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.secondary.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .textSelection(.enabled)
                            
                            // زر النسخ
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
            .navigationTitle("سورسات سون ستور")
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
