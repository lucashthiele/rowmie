import SwiftUI

struct BackupView: View {
    @State var state: BackupState = .noBackup
    var onChooseFolder: () -> Void = {}
    var onBackupNow: () -> Void = {}
    var onImport: () -> Void = {}

    @State private var confirmImport = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s4) {
                header
                switch state {
                case .noBackup: noBackup
                case .configured(let folder, let last): configured(folder, last)
                case .running(let folder, let op): running(folder, op)
                case .failed(let folder, let failure): failed(folder, failure)
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.vertical, RW.Space.s4)
        }
        .background(RW.Palette.bg)
        .navigationTitle("Backup")
        .navigationBarTitleDisplayMode(.large)
        .confirmationDialog(
            "Import backup?", isPresented: $confirmImport, titleVisibility: .visible
        ) {
            Button("Replace current data", role: .destructive) { onImport() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The app’s current data (Plan, Sessions and Workouts) will be replaced with the backup. This cannot be undone.")
        }
    }

    private var header: some View {
        Text("Deleting the app deletes everything. A backup in a Files folder protects your Plan and your Workout history.")
            .font(.subheadline)
            .foregroundStyle(RW.Palette.ink2)
    }

    // MARK: States

    private var noBackup: some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            BackupNotice(
                icon: "exclamationmark.triangle.fill",
                title: String(localized: "No backup set up"),
                message: String(localized: "Your data exists only on this device. Choose a folder to keep the backup in."))
            primaryButton(String(localized: "Choose folder"), icon: "folder.badge.plus", action: onChooseFolder)
        }
    }

    private func configured(_ folder: BackupFolder, _ last: Date?) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            summaryCard(folder, last)
            if last == nil {
                BackupNotice(
                    icon: "info.circle.fill", title: String(localized: "Waiting for the first backup"),
                    message: String(localized: "The automatic backup runs after each Workout. You can also make one now."),
                    tint: RW.Palette.info, background: RW.Palette.infoSoft)
            }
            primaryButton(String(localized: "Back up now"), icon: "arrow.up.doc", action: onBackupNow)
            importButton
            changeFolderButton
        }
    }

    private func running(_ folder: BackupFolder, _ op: BackupOperation) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            summaryCard(folder, nil, showLast: false)
            HStack(spacing: RW.Space.s3) {
                ProgressView()
                Text(op.label).font(.headline).foregroundStyle(RW.Palette.ink)
            }
            .frame(maxWidth: .infinity, minHeight: RW.Size.control)
            .rwCard()
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.updatesFrequently)
        }
    }

    private func failed(_ folder: BackupFolder, _ failure: BackupFailure) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            BackupNotice(
                icon: "xmark.octagon.fill", title: failure.title, message: failure.message,
                tint: RW.Palette.danger, background: RW.Palette.dangerSoft)
            summaryCard(folder, nil, showLast: false)
            primaryButton(String(localized: "Try again"), icon: "arrow.clockwise", action: onBackupNow)
            changeFolderButton
        }
    }

    // MARK: Pieces

    private func summaryCard(_ folder: BackupFolder, _ last: Date?, showLast: Bool = true) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            BackupInfoRow(icon: "folder.fill", label: String(localized: "Folder"), value: "\(folder.name) · \(folder.location)", tint: RW.Palette.lake)
            if showLast {
                Divider().overlay(RW.Palette.separator)
                BackupInfoRow(
                    icon: "clock.arrow.circlepath", label: String(localized: "Last automatic backup"),
                    value: BackupFormat.lastBackup(last),
                    tint: last == nil ? RW.Palette.ink3 : RW.Palette.positive)
            }
        }
        .rwCard()
    }

    private func primaryButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.extraLarge)
        .buttonBorderShape(.capsule)
    }

    private var importButton: some View {
        Button { confirmImport = true } label: {
            Label("Import backup", systemImage: "arrow.down.doc").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.extraLarge)
        .buttonBorderShape(.capsule)
        .accessibilityHint("Replaces the current data with the backup. Asks for confirmation.")
    }

    private var changeFolderButton: some View {
        Button("Change folder", action: onChooseFolder)
            .font(.subheadline)
            .frame(maxWidth: .infinity, minHeight: RW.Size.tap)
    }
}

#Preview("No backup · dark") {
    NavigationStack { BackupView(state: .noBackup) }.preferredColorScheme(.dark)
}
#Preview("Configured · dark") {
    NavigationStack { BackupView(state: .configured(BackupMock.folder, lastBackup: BackupMock.lastBackup)) }
        .preferredColorScheme(.dark)
}
#Preview("Configured · light") {
    NavigationStack { BackupView(state: .configured(BackupMock.folder, lastBackup: BackupMock.lastBackup)) }
        .preferredColorScheme(.light)
}
#Preview("Running · light") {
    NavigationStack { BackupView(state: .running(BackupMock.folder, .exporting)) }.preferredColorScheme(.light)
}
#Preview("Error · dark XXL") {
    NavigationStack { BackupView(state: .failed(BackupMock.folder, .inaccessibleFolder)) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility2)
}
