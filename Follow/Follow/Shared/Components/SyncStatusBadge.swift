import SwiftUI

// MARK: - Sync Status
enum SyncStatus: Equatable {
    case idle
    case syncing
    case completed
    case error(String)

    var icon: String {
        switch self {
        case .idle: return "icloud"
        case .syncing: return "arrow.triangle.2.circlepath.icloud"
        case .completed: return "checkmark.icloud"
        case .error: return "exclamationmark.icloud"
        }
    }

    var color: Color {
        switch self {
        case .idle: return .followSecondaryText
        case .syncing: return .followAccent
        case .completed: return .followAccent
        case .error: return .followAccent // Keeping minimalist charcoal
        }
    }
}

// MARK: - Sync Status Badge
struct SyncStatusBadge: View {
    let status: SyncStatus
    var showLabel: Bool = true

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: status.icon)
                .font(.system(size: 12))
                .foregroundColor(status.color)

            if showLabel {
                Text(statusLabel)
                    .font(.custom("Inter", size: 12).weight(.medium))
                    .foregroundColor(status.color)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.followSurface)
        .cornerRadius(8)
    }

    private var statusLabel: String {
        switch status {
        case .idle:
            return "iCloud Ready"
        case .syncing:
            return "Syncing"
        case .completed:
            return "Synced"
        case .error(let message):
            return message
        }
    }
}
