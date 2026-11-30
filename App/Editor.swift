import SwiftUI
import UniformTypeIdentifiers
import UIKit

@main struct IslandApp: App {
    var body: some Scene { WindowGroup { Editor() } }
}

private struct Output: Identifiable {
    let id = UUID()
    let url: URL
}

private struct FolderExport: UIViewControllerRepresentable {
    let url: URL
    var finish: (Bool) -> Void
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let finish: (Bool) -> Void
        init(_ finish: @escaping (Bool) -> Void) { self.finish = finish }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { finish(!urls.isEmpty) }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finish(false) }
    }
    func makeCoordinator() -> Coordinator { Coordinator(finish) }
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}
}

struct Editor: View {
    @State private var catalog: [Furniture] = []
    @State private var save: IslandSave?
    @State private var residentID = ""
    @State private var selection: Int?
    @State private var query = ""
    @State private var bodyID = 0
    @State private var quantity = 1
    @State private var owned = false
    @State private var importing = false
    @State private var confirmImport = false
    @State private var output: Output?
    @State private var staged: URL?
    @State private var status = ""
    @State private var busy = false
    @State private var history: [URL] = []
    @State private var backupToExport: URL?
    @State private var showHistory = false
    private var backups: URL { URL.applicationSupportDirectory.appendingPathComponent("Backups") }
    private var player: Resident? { save?.residents.first { $0.id == residentID } }
    private var item: Furniture? { catalog.first { $0.id == selection } }

    private var visible: [Furniture] {
        let ids: Set<Int>
        if owned, let player { ids = Set(player.slots.map { player.data.little($0, 2) }) }
        else { ids = [] }
        return catalog.filter { (!owned || ids.contains($0.id)) &&
            (query.isEmpty || $0.name.localizedStandardContains(query) || String($0.id) == query) }
    }

    var body: some View {
        NavigationSplitView {
            List {
                Button("导入岛屿目录", systemImage: "folder.badge.plus") {
                    if save?.residents.contains(where: { $0.added > 0 }) == true { confirmImport = true }
                    else { importing = true }
                }
                Button("原始备份", systemImage: "clock.arrow.circlepath") {
                    do {
                        history = try FileManager.default.contentsOfDirectory(at: backups, includingPropertiesForKeys: [.creationDateKey])
                        showHistory = true
                    } catch { status = "暂无可读取的备份。" }
                }
                if let save {
                    Section("居民") {
                        Picker("收纳归属", selection: $residentID) {
                            ForEach(save.residents) { Text("\($0.name) · \($0.id)").tag($0.id) }
                        }
                    }
                    if let player {
                        Section("房屋收纳") {
                            LabeledContent("可用空格", value: "\(player.free) / \(player.capacity)")
                            LabeledContent("本次新增", value: "\(player.added)")
                            Toggle("仅看已有家具", isOn: $owned)
                        }
                    }
                    Button("导出整座岛", systemImage: "square.and.arrow.up") { export(save) }
                }
                if busy { ProgressView() }
                if !status.isEmpty { Text(status).font(.callout).accessibilityLabel("状态，"+status) }
            }
            .navigationTitle("岛屿收纳")
        } content: {
            List(visible, selection: $selection) { furniture in
                Text(furniture.name).tag(furniture.id)
            }
            .navigationTitle(owned ? "已有家具" : "家具")
            .searchable(text: $query, prompt: "中文名称或编号")
        } detail: {
            if let item {
                Form {
                    Section {
                        if let imageURL = Bundle.main.url(forResource: "\(item.id)-\(bodyID)", withExtension: "webp", subdirectory: "Resources/Previews"),
                           let image = UIImage(contentsOfFile: imageURL.path) {
                            Image(uiImage: image).resizable().interpolation(.high).scaledToFit()
                                .frame(maxWidth: .infinity).frame(height: 200).accessibilityLabel(item.name)
                        }
                        Picker("款式", selection: $bodyID) {
                            ForEach(item.colors) { Text($0.name).tag($0.id) }
                        }
                        if let player {
                            LabeledContent("该款库存", value: "\(player.count(item.id, body: bodyID))")
                            LabeledContent("全部款式", value: "\(player.count(item.id))")
                        }
                    }
                    Section {
                        Stepper("数量　\(quantity)", value: $quantity, in: 1...9000)
                        Button("添加到收纳", systemImage: "plus") { add(item) }
                            .buttonStyle(.glassProminent).disabled(player == nil)
                    } footer: { Text("只使用已解锁的空格。导出后生效。") }
                }
                .navigationTitle(item.name)
            } else {
                ContentUnavailableView("选择家具", systemImage: "chair.lounge", description: Text("从目录选择物品，查看款式和库存。"))
            }
        }
        .navigationSplitViewStyle(.balanced)
        .disabled(busy)
        .onChange(of: selection) { _, _ in bodyID = item?.colors.first?.id ?? 0; quantity = 1 }
        .task {
            do {
                guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json", subdirectory: "Resources") else { throw SaveIssue("缺少家具目录。") }
                catalog = try JSONDecoder().decode([Furniture].self, from: Data(contentsOf: url))
                selection = catalog.first?.id
            } catch { status = error.localizedDescription }
        }
        .confirmationDialog("导入将结束当前编辑，已导出的副本会保留。", isPresented: $confirmImport) {
            Button("继续导入") { importing = true }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.folder]) { result in
            do { open(try result.get()) } catch { status = error.localizedDescription }
        }
        .sheet(isPresented: $showHistory, onDismiss: {
            if let url = backupToExport {
                backupToExport = nil
                output = Output(url: url)
            }
        }) {
            NavigationStack {
                List(history.sorted { date($0) > date($1) }, id: \.self) { url in
                    Button {
                        backupToExport = url
                        showHistory = false
                    } label: {
                        VStack(alignment: .leading) { Text(date(url).formatted()); Text(url.lastPathComponent).font(.caption) }
                    }
                }.navigationTitle("导出原始备份")
            }
        }
        .sheet(item: $output, onDismiss: {
            if let staged { try? FileManager.default.removeItem(at: staged); self.staged = nil }
        }) { file in
            FolderExport(url: file.url) { done in
                status = done ? "目录已导出。" : "已取消导出。"
                output = nil
            }
        }
    }

    private func date(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
    }

    private func add(_ item: Furniture) {
        guard let index = save?.residents.firstIndex(where: { $0.id == residentID }) else { return }
        do {
            try save?.residents[index].add(item, body: bodyID, quantity: quantity)
            status = "已添加 \(quantity) 件\(item.name)。"
        } catch { status = error.localizedDescription }
    }

    private func open(_ url: URL) {
        busy = true
        status = "正在备份并校验…"
        let destination = backups
        Task {
            defer { busy = false }
            do {
                let imported = try await Task.detached {
                    let scope = url.startAccessingSecurityScopedResource()
                    defer { if scope { url.stopAccessingSecurityScopedResource() } }
                    var error: NSError?
                    var result: Result<IslandSave, Error>?
                    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { folder in
                        result = Result { try IslandSave.open(folder, backups: destination) }
                    }
                    if let error { throw error }
                    guard let result else { throw SaveIssue("无法读取所选目录。") }
                    return try result.get()
                }.value
                save = imported
                residentID = imported.residents[0].id
                status = "已备份，存档校验通过。"
            } catch { status = error.localizedDescription }
        }
    }

    private func export(_ snapshot: IslandSave) {
        busy = true
        status = "正在生成并校验副本…"
        Task {
            defer { busy = false }
            do {
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("Island-" + UUID().uuidString)
                try await Task.detached { try snapshot.export(to: url) }.value
                staged = url
                output = Output(url: url)
            } catch { status = error.localizedDescription }
        }
    }
}
