import SwiftUI
import UIKit

/// “我的”页里的下载管理：查看、删除、导出已经下载到本机的歌曲。
struct DownloadLibraryView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var files: [URL] = []
    @State private var exportItems: [URL] = []
    @State private var showExporter = false
    @State private var pendingDelete: URL?

    private var directory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("BeansDownloads", isDirectory: true)
    }

    private var totalSizeText: String {
        let total = files.reduce(Int64(0)) { partial, url in
            let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
            let size = (attrs?[.size] as? Int64) ?? 0
            return partial + size
        }
        return ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
    }

    var body: some View {
        BeansNavigationStack {
            Group {
                if files.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "arrow.down.circle")
                            .font(.system(size: 42, weight: .light))
                            .foregroundStyle(Color.beansComment)
                        Text("还没有下载的歌曲")
                            .font(BeansFont.appFont(15, .semibold))
                            .foregroundStyle(Color.beansLabel)
                        Text("在歌曲或歌单里点“下载”，文件会保存在这里")
                            .font(BeansFont.appFont(12))
                            .foregroundStyle(Color.beansComment)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        Section {
                            ForEach(files, id: \.self) { url in
                                row(for: url)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            delete(url)
                                        } label: {
                                            Label("删除", systemImage: "trash")
                                        }
                                    }
                            }
                        } header: {
                            Text("共 \(files.count) 首 · \(totalSizeText)")
                        }
                    }
                    .listStyle(.plain)
                    .beansScrollContentBackgroundHidden()
                }
            }
            .navigationTitle("下载管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            exportItems = files
                            showExporter = true
                        } label: {
                            Label("全部导出", systemImage: "square.and.arrow.up")
                        }
                        Button {
                            exportItems = files
                            showExporter = true
                            UIPasteboard.general.string = directory.path
                        } label: {
                            Label("复制文件夹路径", systemImage: "doc.on.doc")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .disabled(files.isEmpty)
                }
            }
            .onAppear(perform: reload)
        }
        .sheet(isPresented: $showExporter, onDismiss: { exportItems = [] }) {
            ShareSheet(items: exportItems)
        }
        .modifier(BeansSheetModifier(detents: [.large], dragIndicator: true))
    }

    private func row(for url: URL) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "music.note")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.beansAmber)
                .frame(width: 30, height: 30)
                .background(Color.beansAmber.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(url.deletingPathExtension().lastPathComponent)
                    .font(BeansFont.appFont(14, .medium))
                    .foregroundStyle(Color.beansLabel)
                    .lineLimit(1)
                Text(fileSubtitle(url))
                    .font(BeansFont.appFont(11))
                    .foregroundStyle(Color.beansComment)
            }
            Spacer(minLength: 8)
            Button {
                exportItems = [url]
                showExporter = true
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.beansComment)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .contentShape(Rectangle())
        .contextMenu {
            Button {
                exportItems = [url]
                showExporter = true
            } label: {
                Label("导出", systemImage: "square.and.arrow.up")
            }
            Button(role: .destructive) {
                delete(url)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    private func fileSubtitle(_ url: URL) -> String {
        var parts: [String] = []
        let ext = url.pathExtension.uppercased()
        if !ext.isEmpty { parts.append(ext) }
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let size = attrs[.size] as? Int64 {
            parts.append(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))
        }
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let date = attrs[.modificationDate] as? Date {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            parts.append(formatter.string(from: date))
        }
        return parts.joined(separator: " · ")
    }

    private func delete(_ url: URL) {
        BeansHaptics.tap()
        try? FileManager.default.removeItem(at: url)
        reload()
        ToastCenter.shared.show("已删除", duration: 1.5)
    }

    private func reload() {
        let manager = FileManager.default
        guard let contents = try? manager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            files = []
            return
        }
        files = contents
            .filter { !$0.hasDirectoryPath }
            .filter { !$0.lastPathComponent.hasPrefix(".") }
            .sorted { lhs, rhs in
                let left = (try? lhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let right = (try? rhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return left > right
            }
    }
}