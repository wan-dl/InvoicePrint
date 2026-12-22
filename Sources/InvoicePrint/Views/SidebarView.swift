import SwiftUI
import InvoicePrintCore

struct SidebarView: View {
    @EnvironmentObject var state: AppState

    @FocusState private var amountFocused: Bool
    @Namespace private var sidebarSpace
    @State private var checkboxInset: CGFloat = 8
    private let cardLeadingMargin: CGFloat = 3

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if state.items.isEmpty {
                emptyHint
            } else {
                HStack {
                    Toggle("全选", isOn: Binding(
                        get: { state.selectedIDs.count == state.items.count },
                        set: { state.selectAll($0) }
                    ))
                    .toggleStyle(InvoiceCheckboxStyle(mixed: !state.selectedIDs.isEmpty && state.selectedIDs.count < state.items.count))
                    .disabled(state.automaticSelection)
                    Spacer()
                    Text("已选 \(state.selectedIDs.count)/\(state.items.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .padding(.leading, checkboxInset)
                .padding(.trailing, 14)
                .padding(.vertical, 6)
                fileList
                Divider()
                amountControls
            }
        }
        .coordinateSpace(name: sidebarSpace)
    }

    private var amountControls: some View {
        VStack(alignment: .leading, spacing: 5) {
            Toggle("自动计算合适金额", isOn: $state.automaticSelection)
                .font(.callout.weight(.semibold))
                .toggleStyle(InvoiceCheckboxStyle())
            if state.automaticSelection {
                HStack(spacing: 8) {
                    Text("目标打印金额")
                        .font(.caption.weight(.medium))
                        .fixedSize()
                        .foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        Text("¥").foregroundStyle(.secondary)
                        TextField("留空打印全部", text: $state.targetAmount)
                            .textFieldStyle(.plain)
                            .focused($amountFocused)
                            .accessibilityLabel("目标打印金额（元）")
                        if !state.targetAmount.isEmpty {
                            Button { state.targetAmount = "" } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("清除目标金额")
                            .help("清除目标金额")
                        }
                    }
                    .font(.body.monospacedDigit())
                    .padding(.horizontal, 9)
                    .frame(height: 26)
                    .background(Color.accentColor.opacity(amountFocused ? 0.09 : 0.045), in: RoundedRectangle(cornerRadius: 6))
                    .overlay {
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(amountFocused ? Color.accentColor : Color.secondary.opacity(0.25))
                            .allowsHitTesting(false)
                    }
                }
            }
            Text(state.selectionSummary)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, max(0, checkboxInset - cardLeadingMargin))
        .padding(.trailing, 12)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .padding(.leading, cardLeadingMargin)
        .padding(.trailing, 8)
        .padding(.vertical, 4)
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("发票文件")
                    .font(.headline)
                if !state.items.isEmpty {
                    Button { state.copyAmount(state.totalAmount) } label: {
                        Text("全部合计 \(AmountExtractor.format(state.totalAmount))")
                            .font(.callout.monospacedDigit())
                    }
                    .buttonStyle(.plain)
                    .help("点击复制全部已识别发票的合计金额")
                }
            }

            Spacer()

            Menu {
                Button { state.addFiles() } label: { Label("添加文件…", systemImage: "doc.badge.plus") }
                Button { state.addDirectory() } label: { Label("添加文件夹…", systemImage: "folder.badge.plus") }
                Button { state.isDownloadPresented = true } label: { Label("从链接下载…", systemImage: "arrow.down.to.line") }
                Divider()
                Menu("排序方式") {
                    ForEach(SortMode.allCases) { mode in
                        Button(mode.title) { state.sortItems(mode) }
                    }
                }
                Divider()
                Button(role: .destructive) { state.clear() } label: { Label("清空列表", systemImage: "trash") }
                    .disabled(state.items.isEmpty)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private var fileList: some View {
        List {
            ForEach(state.items) { item in
                FileRow(item: item)
                    .background {
                        if item.id == state.items.first?.id {
                            GeometryReader { geometry in
                                let inset = geometry.frame(in: .named(sidebarSpace)).minX
                                Color.clear
                                    .onAppear { checkboxInset = inset }
                                    .onChange(of: inset) { checkboxInset = $0 }
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
            }
            .onMove { state.move(from: $0, to: $1) }
            .onDelete { state.remove(at: $0) }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private var emptyHint: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "tray.and.arrow.down")
                .font(.system(size: 42, weight: .light))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
            VStack(spacing: 4) {
                Text("拖入发票文件")
                    .font(.callout.weight(.medium))
                Text("支持 PDF、PNG、JPG、HEIC、TIFF")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button {
                state.addFiles()
            } label: {
                Label("添加文件", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

struct FileRow: View {
    @EnvironmentObject var state: AppState
    let item: InputItem
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 7) {
            Toggle("选择打印 \(item.name)", isOn: Binding(
                get: { state.selectedIDs.contains(item.id) },
                set: { state.setSelected($0, item: item) }
            ))
            .toggleStyle(InvoiceCheckboxStyle(showsLabel: false))
            .disabled(state.automaticSelection)

            Text(item.name)
                .font(.callout)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)
                .help("\(item.name) · \(item.origin.title) · \(item.pageCount) 页")

            Text(state.amounts[item.id].map(AmountExtractor.format) ?? "—")
                .font(.callout.monospacedDigit())
                .foregroundStyle(state.selectedIDs.contains(item.id) ? Color.primary : .secondary)
                .fixedSize()
                .help("识别金额")
        }
        .padding(.trailing, 18)
        .frame(minHeight: 30)
        .overlay(alignment: .trailing) {
            if hovering {
                Button { state.remove(item) } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("移除")
            }
        }
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .contextMenu {
            Button("移除发票") { state.remove(item) }
        }
    }
}

private struct InvoiceCheckboxStyle: ToggleStyle {
    var mixed = false
    var showsLabel = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let marked = mixed || configuration.isOn
        let shape = RoundedRectangle(cornerRadius: 4, style: .continuous)
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 7) {
                ZStack {
                    shape.fill(marked ? Color.accentColor : Color.clear)
                    if marked {
                        Image(systemName: mixed ? "minus" : "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        shape.strokeBorder(Color.secondary.opacity(0.45))
                    }
                }
                .frame(width: 14, height: 14)
                .opacity(isEnabled ? 1 : 0.65)
                if showsLabel { configuration.label }
            }
            .frame(minHeight: 22)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(.checkbox)
                .accessibilityValue(mixed ? "部分选中" : configuration.isOn ? "已选中" : "未选中")
        }
    }
}
