import Foundation
import SwiftUI

/// 轻量播放诊断日志：记录最近若干次"点歌→解析"的过程，方便定位播不出来的原因。
final class PlaybackDiag: ObservableObject {
    static let shared = PlaybackDiag()

    struct Entry: Identifiable {
        let id = UUID()
        let at: Date
        let text: String
    }

    @Published private(set) var entries: [Entry] = []

    private init() {}

    func log(_ text: String) {
        let stamp = Self.formatter.string(from: Date())
        print("[Beans播放] \(text)")
        if Thread.isMainThread {
            append("[\(stamp)] \(text)")
        } else {
            DispatchQueue.main.async { [weak self] in self?.append("[\(stamp)] \(text)") }
        }
    }

    private func append(_ text: String) {
        entries.append(Entry(at: Date(), text: text))
        if entries.count > 160 { entries.removeFirst(entries.count - 160) }
    }

    func clear() {
        entries = []
    }

    var allText: String {
        entries.map(\.text).joined(separator: "\n")
    }

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()
}

/// 播放诊断面板：给用户看（也能截图反馈）的解析明细。
struct PlaybackDiagSheet: View {
    @ObservedObject private var diag = PlaybackDiag.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if diag.entries.isEmpty {
                        Text("还没有记录。去点一首歌，再回来这里看。")
                            .font(BeansFont.appFont(12))
                            .foregroundStyle(Color.beansComment)
                    } else {
                        ForEach(diag.entries.reversed()) { entry in
                            Text(entry.text)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(Color.beansLabel)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .textSelection(.enabled)
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("播放诊断")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("清空") { diag.clear() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}