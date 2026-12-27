import RapidFileCore
import SwiftUI

extension GrantedFolder {
    /// The home folder is called what it is, not by the short name of the account.
    @MainActor
    var title: String {
        kind(home: FolderAccess.home.path) == .home ? String(localized: "Home Folder") : name
    }

    @MainActor
    var symbol: String {
        guard isReachable else { return "folder.badge.questionmark" }
        return switch kind(home: FolderAccess.home.path) {
        case .home: "house"
        case .volume: "externaldrive"
        case .folder: "folder"
        }
    }
}

/// The pane "Folders": every granted folder, also one that cannot be reached right now.
struct FoldersView: View {
    @ObservedObject var access: FolderAccess
    @State private var selection: String?

    var body: some View {
        let selected = access.folders.first { $0.id == selection }
        return VStack(alignment: .leading, spacing: 8) {
            Text("The app may create files in these folders and everything in them.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            List(selection: $selection) {
                ForEach(access.folders) { folder in
                    Label {
                        VStack(alignment: .leading) {
                            Text(verbatim: folder.title)
                            if !folder.isReachable {
                                Text("Not reachable at the moment")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } icon: {
                        Image(systemName: folder.symbol)
                            .accessibilityHidden(true)
                    }
                    // Tells folders of the same name apart.
                    .help(folder.path ?? "")
                    .tag(folder.id)
                }
            }
            .listStyle(.bordered(alternatesRowBackgrounds: true))
            HStack(spacing: 6) {
                Button {
                    Task { await access.chooseFolder() }
                } label: {
                    Image(systemName: "plus").frame(width: 14, height: 14)
                }
                .help("Add Folder")
                .accessibilityLabel("Add Folder")
                Button {
                    if let selected { access.remove(selected) }
                } label: {
                    Image(systemName: "minus").frame(width: 14, height: 14)
                }
                .disabled(selected == nil)
                .help("Remove Folder")
                .accessibilityLabel("Remove Folder")
            }
        }
        .padding(20)
        .frame(width: 680, height: 300)
    }
}
