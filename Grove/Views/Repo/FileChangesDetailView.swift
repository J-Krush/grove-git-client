import SwiftUI

struct FileChangesDetailView: View {
    let fileChange: FileChange
    let diffText: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(fileChange.fileName)
                        .font(.headline)

                    if !fileChange.directory.isEmpty {
                        Text(fileChange.directory)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Text(fileChange.status.label)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(statusColor.opacity(0.12), in: Capsule())
                    .foregroundStyle(statusColor)

                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            .padding()

            Divider()

            // Diff content
            ScrollView([.horizontal, .vertical]) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(diffLines.enumerated()), id: \.offset) { index, line in
                        HStack(spacing: 0) {
                            Text("\(index + 1)")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.tertiary)
                                .frame(width: 44, alignment: .trailing)
                                .padding(.trailing, 8)

                            Text(line.text)
                                .font(.system(.body, design: .monospaced))
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 1)
                        .background(line.type.backgroundColor)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(minWidth: 600, minHeight: 400)
    }

    private var statusColor: Color {
        switch fileChange.status {
        case .added, .untracked: return .green
        case .modified, .renamed: return .orange
        case .deleted: return .red
        }
    }

    private var diffLines: [DiffLine] {
        diffText.components(separatedBy: "\n").map { DiffLine(rawLine: $0) }
    }
}

// MARK: - Diff Line Model

private struct DiffLine {
    let text: String
    let type: LineType

    init(rawLine: String) {
        text = rawLine
        if rawLine.hasPrefix("@@") {
            type = .hunkHeader
        } else if rawLine.hasPrefix("+") {
            type = .addition
        } else if rawLine.hasPrefix("-") {
            type = .removal
        } else {
            type = .context
        }
    }

    enum LineType {
        case addition
        case removal
        case hunkHeader
        case context

        var backgroundColor: Color {
            switch self {
            case .addition: return Color.green.opacity(0.12)
            case .removal: return Color.red.opacity(0.12)
            case .hunkHeader: return Color.cyan.opacity(0.10)
            case .context: return .clear
            }
        }
    }
}
