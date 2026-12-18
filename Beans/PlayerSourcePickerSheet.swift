import SwiftUI

/// 播放页的音源选择面板：自动 / 指定某个已启用音源。
/// 指定后仅对当前歌曲重新解析，不改动其它设置。
struct PlayerSourcePickerSheet: View {
    @ObservedObject private var store = UnblockSourceStore.shared
    @Environment(\.dismiss) private var dismiss

    let lockedSourceID: String?
    let onSelect: (String?, String?) -> Void

    private var enabledSources: [ThirdPartySource] {
        store.sources.filter(\.enabled)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    row(title: "自动切换（推荐）", subtitle: "按音源顺序依次尝试，失败自动换下一个", selected: lockedSourceID == nil) {
                        onSelect(nil, nil)
                        dismiss()
                    }
                } footer: {
                    Text("手动指定后，这首歌只用这一个音源；播放失败不会自动换源，可在播放页再点这里换回来。")
                }

                if enabledSources.isEmpty {
                    Section {
                        Text("还没有启用任何自定义音源")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section("已启用音源") {
                        ForEach(enabledSources) { source in
                            row(title: source.name, subtitle: nil, selected: lockedSourceID == source.id) {
                                onSelect(source.id, source.name)
                                dismiss()
                            }
                        }
                    }
                }
            }
            .navigationTitle("选择音源")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private func row(title: String, subtitle: String?, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .foregroundStyle(.primary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .buttonStyle(.plain)
    }
}