import SwiftUI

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
                    .font(.caption)
                    .foregroundColor(status.color)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(status.color.opacity(0.1))
        .cornerRadius(12)
    }

    private var statusLabel: String {
        switch status {
        case .idle:
            return "Ready"
        case .syncing:
            return "Syncing"
        case .completed:
            return "Up to Date"
        case .error(let message):
            return message
        }
    }
}

// MARK: - Sync Progress View
struct SyncProgressView: View {
    let progress: Double
    let status: SyncStatus

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                SyncStatusBadge(status: status)

                Spacer()

                Text("\(Int(progress * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            ProgressView(value: progress)
                .progressViewStyle(.linear)
                .tint(status.color)
        }
    }
}

// MARK: - Sync Indicator
struct SyncIndicator: View {
    let status: SyncStatus
    @State private var isAnimating = false

    var body: some View {
        Circle()
            .fill(status.color)
            .frame(width: 8, height: 8)
            .overlay(
                Circle()
                    .stroke(status.color.opacity(0.3), lineWidth: 2)
                    .scaleEffect(isAnimating ? 2 : 1)
                    .opacity(isAnimating ? 0 : 1)
            )
            .onAppear {
                if status == .syncing {
                    startAnimating()
                }
            }
            .onChange(of: status) { newStatus in
                if newStatus == .syncing {
                    startAnimating()
                } else {
                    isAnimating = false
                }
            }
    }

    private func startAnimating() {
        withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: false)) {
            isAnimating = true
        }
    }
}

// MARK: - CloudKit Status Badge
struct CloudKitStatusBadge: View {
    @StateObject private var syncManager = CloudKitSyncManager.shared

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: syncStatusIcon)
                .font(.system(size: 12))
                .foregroundColor(syncStatusColor)

            Text(syncStatusText)
                .font(.caption)
                .foregroundColor(syncStatusColor)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(syncStatusColor.opacity(0.1))
        .cornerRadius(12)
    }

    private var syncStatusIcon: String {
        switch syncManager.syncStatus {
        case .idle:
            return "icloud"
        case .syncing:
            return "arrow.triangle.2.circlepath.icloud"
        case .completed:
            return "checkmark.icloud"
        case .error:
            return "exclamationmark.icloud"
        }
    }

    private var syncStatusColor: Color {
        switch syncManager.syncStatus {
        case .idle:
            return .secondary
        case .syncing:
            return .blue
        case .completed:
            return .green
        case .error:
            return .red
        }
    }

    private var syncStatusText: String {
        switch syncManager.syncStatus {
        case .idle:
            return "iCloud Ready"
        case .syncing:
            return "Syncing..."
        case .completed:
            return "Synced"
        case .error(let message):
            return message
        }
    }
}

// MARK: - Preview
struct SyncStatusBadge_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 16) {
            SyncStatusBadge(status: .idle)
            SyncStatusBadge(status: .syncing)
            SyncStatusBadge(status: .completed)
            SyncStatusBadge(status: .error("Connection failed"))

            SyncProgressView(progress: 0.6, status: .syncing)

            HStack(spacing: 16) {
                SyncIndicator(status: .idle)
                SyncIndicator(status: .syncing)
                SyncIndicator(status: .completed)
                SyncIndicator(status: .error(""))
            }
        }
        .padding()
    }
}
