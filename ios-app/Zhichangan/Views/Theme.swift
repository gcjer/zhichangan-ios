import SwiftUI
import Foundation

enum DS {
    static let canvas = Color(red: 0.949, green: 0.961, blue: 0.980)
    static let canvasTop = Color(red: 0.863, green: 0.933, blue: 1.0)
    static let card = Color.white
    static let cardAlt = Color(red: 0.945, green: 0.957, blue: 0.976)
    static let fill = Color(red: 0.894, green: 0.922, blue: 0.957)
    static let stroke = Color(red: 0.800, green: 0.843, blue: 0.898)
    static let separator = Color(red: 0.863, green: 0.894, blue: 0.937)
    static let ink = Color(red: 0.071, green: 0.125, blue: 0.224)
    static let inkSoft = Color(red: 0.239, green: 0.314, blue: 0.420)
    static let muted = Color(red: 0.337, green: 0.404, blue: 0.494)
    static let faint = Color(red: 0.471, green: 0.541, blue: 0.635)
    static let accent = Color(red: 0.0, green: 0.392, blue: 0.851)
    static let success = Color(red: 0.0, green: 0.463, blue: 0.345)
    static let warning = Color(red: 0.639, green: 0.294, blue: 0.0)
    static let danger = Color(red: 0.773, green: 0.169, blue: 0.196)
    static let successSoft = Color(red: 0.863, green: 0.973, blue: 0.925)
    static let dangerSoft = Color(red: 1.0, green: 0.914, blue: 0.922)
    static let fillBlue = Color(red: 0.878, green: 0.933, blue: 1.0)
    static let radius: CGFloat = 22
    static let radiusSm: CGFloat = 16
    static let radiusXs: CGFloat = 10
}

extension View {
    func cardStyle(padding: CGFloat = 16, radius: CGFloat = DS.radius) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DS.card)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

struct Hairline: View {
    var body: some View {
        Rectangle()
            .fill(DS.separator)
            .frame(height: 0.5)
    }
}

struct PrimaryButton: View {
    let title: String
    var loading = false
    var enabled = true
    var color: Color = DS.accent
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if loading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.85)
                }
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(enabled && !loading ? color : DS.faint)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled || loading)
    }
}

struct PillBadge: View {
    let text: String
    var color: Color = DS.ink
    var background: Color = Color.white.opacity(0.72)

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(background)
            .clipShape(Capsule())
    }
}

struct SectionHeader: View {
    let title: String
    var trailing: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(DS.ink)
            Spacer()
            if let trailing = trailing, let action = action {
                Button(action: action) {
                    Text(trailing)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(DS.accent)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 8)
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var tone: Color = DS.ink

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(label)
                .font(.system(size: 15))
                .foregroundColor(DS.inkSoft)
            Spacer(minLength: 12)
            Text(value)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(tone)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 11)
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    var unit: String = ""
    var subtitle: String = ""
    var progress: Double? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 13))
                .foregroundColor(DS.muted)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(DS.ink)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 12))
                        .foregroundColor(DS.muted)
                }
            }
            if let progress = progress {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(DS.cardAlt)
                        Capsule().fill(DS.accent)
                            .frame(width: max(0, min(1, progress)) * geo.size.width)
                    }
                }
                .frame(height: 5)
            }
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(DS.muted)
                    .lineLimit(1)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DS.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct ToastOverlay: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color.black.opacity(0.78))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 24)
            .padding(.bottom, 76)
            .transition(.opacity.combined(with: .move(edge: .bottom)))
    }
}

func fmt(_ value: Double?, _ format: String = "%.1f", fallback: String = "—") -> String {
    guard let value = value else { return fallback }
    return String(format: format, value)
}

func fmtInt(_ value: Int?, suffix: String = "", fallback: String = "—") -> String {
    guard let value = value else { return fallback }
    return "\(value)\(suffix)"
}

func onOff(_ value: Int, off: String = "已关闭", on: String = "已开启") -> String {
    value == 0 ? off : on
}
