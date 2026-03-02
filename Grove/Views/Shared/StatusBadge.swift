import SwiftUI

/// A small status indicator badge.
struct StatusBadge: View {
    enum Status {
        case synced
        case unsaved
        case sharing
        case error

        var label: String {
            switch self {
            case .synced: return "Up to date"
            case .unsaved: return "Unsaved changes"
            case .sharing: return "Sharing..."
            case .error: return "Error"
            }
        }

        var icon: String {
            switch self {
            case .synced: return "checkmark.circle.fill"
            case .unsaved: return "circle.fill"
            case .sharing: return "arrow.up.circle.fill"
            case .error: return "exclamationmark.circle.fill"
            }
        }

        var color: Color {
            switch self {
            case .synced: return .green
            case .unsaved: return .orange
            case .sharing: return .blue
            case .error: return .red
            }
        }
    }

    let status: Status

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: status.icon)
                .font(.caption2)
            Text(status.label)
                .font(.caption)
        }
        .foregroundStyle(status.color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(status.color.opacity(0.1), in: Capsule())
    }
}
