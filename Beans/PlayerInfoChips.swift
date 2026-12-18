import SwiftUI

/// 歌名下面那一排「音源 / 音质 / 倍速」胶囊，所有播放页风格共用。
/// 音源点开可换音源，音质点开可换音质，倍速点开可换速度。
struct PlayerInfoChips: View {
    @EnvironmentObject private var player: PlayerManager

    var textColor: Color = Color.beansLabel
    var accentColor: Color = Color.beansAmber
    /// 唱片模式这类空间紧的地方可以只留音质 + 倍速。
    var showsSourceChip: Bool = true
    var fontSize: CGFloat = 11

    @State private var showSourcePicker = false

    private let rateOptions: [Double] = [0.75, 1.0, 1.25, 1.5, 2.0]

    private var qualityChoices: [ThirdPartyAudioQuality] {
        ThirdPartyAudioQuality.supported(for: player.currentSong?.source ?? .netease)
    }

    private var preferredQuality: ThirdPartyAudioQuality {
        NetworkAudioQuality.thirdPartyPreferred
    }

    var body: some View {
        HStack(spacing: 8) {
            if showsSourceChip {
                Button {
                    BeansHaptics.tap()
                    showSourcePicker = true
                } label: {
                    HStack(spacing: 5) {
                        if player.isResolvingSource {
                            ProgressView()
                                .controlSize(.mini)
                                .tint(textColor.opacity(0.7))
                        } else {
                            Circle()
                                .fill(accentColor)
                                .frame(width: 5, height: 5)
                        }
                        Text(beansCompactSourceTitle(player.activeSourceName ?? "官方音源"))
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 7, weight: .semibold))
                            .opacity(0.5)
                    }
                    .font(.system(size: fontSize, weight: .medium))
                    .foregroundStyle(textColor.opacity(0.88))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule())
                }
                .buttonStyle(.plain)
            }

            Menu {
                ForEach(qualityChoices, id: \.self) { quality in
                    Button {
                        BeansHaptics.select()
                        NetworkAudioQuality.setThirdPartyPreferred(quality)
                        player.applyPreferredQualityChange()
                    } label: {
                        if quality == preferredQuality {
                            Label(quality.displayName, systemImage: "checkmark")
                        } else {
                            Text(quality.displayName)
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(player.currentQualityLabel)
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 7, weight: .semibold))
                        .opacity(0.5)
                }
                .font(.system(size: fontSize, weight: .semibold))
                .foregroundStyle(accentColor)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(accentColor.opacity(0.16), in: Capsule())
            }

            Menu {
                ForEach(rateOptions, id: \.self) { rate in
                    Button {
                        BeansHaptics.select()
                        player.setRate(rate)
                    } label: {
                        if abs(rate - player.rate) < 0.001 {
                            Label(beansRateLabel(rate), systemImage: "checkmark")
                        } else {
                            Text(beansRateLabel(rate))
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(beansRateLabel(player.rate))
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 7, weight: .semibold))
                        .opacity(0.5)
                }
                .font(.system(size: fontSize, weight: .semibold))
                .foregroundStyle(textColor.opacity(0.88))
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
            }
        }
        .sheet(isPresented: $showSourcePicker) {
            PlayerSourcePickerSheet(lockedSourceID: player.lockedSourceID) { id, name in
                player.selectAudioSource(id: id, name: name)
                showSourcePicker = false
            }
            .presentationDetents([.medium, .large])
        }
    }
}

/// 「聆澜音源(赞助版)[过期: 27-09-01 14:46:47]」→「聆澜音源」
func beansCompactSourceTitle(_ raw: String) -> String {
    var text = raw
    if let cut = text.firstIndex(where: { $0 == "[" || $0 == "【" }) {
        text = String(text[text.startIndex..<cut])
    }
    for suffix in ["（赞助版）", "(赞助版)", "（赞助）", "(赞助)"] {
        text = text.replacingOccurrences(of: suffix, with: "")
    }
    text = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if text.isEmpty { text = "音源" }
    if text.count > 10 {
        text = String(text.prefix(9)) + "…"
    }
    return text
}

func beansRateLabel(_ rate: Double) -> String {
    if abs(rate - rate.rounded()) < 0.001 {
        return String(format: "%.0fx", rate)
    }
    var text = String(format: "%.2f", rate)
    while text.hasSuffix("0") { text.removeLast() }
    return text + "x"
}