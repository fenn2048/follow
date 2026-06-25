import SwiftUI

// MARK: - Reader View
struct ReaderView: View {
    let book: Book

    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel: ReaderViewModel
    @State private var showSidebar = false
    @State private var showSearch = false
    @State private var showSettings = false

    init(book: Book) {
        self.book = book
        self._viewModel = StateObject(wrappedValue: ReaderViewModel(book: book))
    }

    var body: some View {
        ZStack {
            // Background
            viewModel.readerBackgroundColor
                .ignoresSafeArea()

            // Content
            VStack(spacing: 0) {
                // Top Toolbar
                ReaderToolbar(
                    book: book,
                    showSidebar: $showSidebar,
                    showSearch: $showSearch,
                    showSettings: $showSettings
                )

                // Reader Content
                ZStack {
                    // Main Content
                    readerContent
                        .gesture(
                            DragGesture(minimumDistance: 50)
                                .onEnded { value in
                                    if value.translation.width < 0 {
                                        // Swipe left - next page
                                        viewModel.nextPage()
                                    } else if value.translation.width > 0 {
                                        // Swipe right - previous page
                                        viewModel.previousPage()
                                    }
                                }
                        )

                    // Sidebar
                    if showSidebar {
                        HStack(spacing: 0) {
                            TOCView(
                                items: viewModel.tableOfContents,
                                currentItem: viewModel.currentTOCItem,
                                onSelect: { item in
                                    viewModel.navigateToItem(item)
                                    showSidebar = false
                                }
                            )
                            .frame(width: 280)
                            .background(Color(NSColor.windowBackgroundColor))

                            Spacer()
                        }
                        .transition(.move(edge: .leading))
                    }

                    // Search Panel
                    if showSearch {
                        VStack {
                            SearchView(
                                searchText: $viewModel.searchText,
                                searchResults: viewModel.searchResults,
                                onSelect: { result in
                                    viewModel.navigateToSearchResult(result)
                                    showSearch = false
                                }
                            )
                            Spacer()
                        }
                        .transition(.move(edge: .top))
                    }
                }
                .animation(.easeInOut(duration: 0.3), value: showSidebar)
                .animation(.easeInOut(duration: 0.3), value: showSearch)

                // Bottom Bar
                PageIndicator(
                    currentPage: viewModel.currentPage,
                    totalPages: viewModel.totalPages,
                    percentage: viewModel.percentage,
                    onPageChange: { page in
                        viewModel.goToPage(page)
                    }
                )
            }

            // Settings Panel
            if showSettings {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .onTapGesture {
                        showSettings = false
                    }

                HStack {
                    Spacer()
                    ReaderSettingsPanel(
                        fontSize: $viewModel.fontSize,
                        fontFamily: $viewModel.fontFamily,
                        lineSpacing: $viewModel.lineSpacing,
                        paragraphSpacing: $viewModel.paragraphSpacing,
                        backgroundColor: $viewModel.backgroundColor,
                        textColor: $viewModel.textColor,
                        isSinglePage: $viewModel.isSinglePage
                    )
                    .frame(width: 300)
                    .background(Color(NSColor.windowBackgroundColor))
                    .transition(.move(edge: .trailing))
                }
            }
        }
        .onAppear {
            viewModel.loadLastReadingPosition()
        }
        .onDisappear {
            viewModel.saveReadingProgress()
        }
        .onTapGesture { location in
            handleTap(at: location)
        }
        .keyboardShortcut(.leftArrow, modifiers: []) {
            viewModel.previousPage()
        }
        .keyboardShortcut(.rightArrow, modifiers: []) {
            viewModel.nextPage()
        }
        .keyboardShortcut("f", modifiers: .control) {
            toggleFullScreen()
        }
    }

    // MARK: - Reader Content
    @ViewBuilder
    private var readerContent: some View {
        switch book.wrappedFormat {
        case .epub:
            EPUBReaderView(viewModel: viewModel)
        case .pdf:
            PDFReaderView(viewModel: viewModel)
        case .txt:
            TXTReaderView(viewModel: viewModel)
        }
    }

    // MARK: - Handle Tap
    private func handleTap(at location: CGPoint) {
        let screenWidth = NSApp.keyWindow?.frame.width ?? 1000
        let tapX = location.x

        // Left third - previous page
        if tapX < screenWidth / 3 {
            viewModel.previousPage()
        }
        // Right third - next page
        else if tapX > screenWidth * 2 / 3 {
            viewModel.nextPage()
        }
        // Middle third - toggle UI
        else {
            withAnimation {
                showSettings = false
            }
        }
    }

    // MARK: - Toggle Full Screen
    private func toggleFullScreen() {
        NSApp.keyWindow?.toggleFullScreen(nil)
    }
}

// MARK: - Reader Toolbar
struct ReaderToolbar: View {
    let book: Book
    @Binding var showSidebar: Bool
    @Binding var showSearch: Bool
    @Binding var showSettings: Bool

    @EnvironmentObject var appState: AppState

    var body: some View {
        HStack {
            // Back Button
            Button(action: { appState.selectedBook = nil }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .medium))
            }
            .buttonStyle(.plain)
            .padding(8)

            // Title
            Text(book.wrappedTitle)
                .font(.system(size: 14, weight: .medium))
                .lineLimit(1)

            Spacer()

            // Toolbar Buttons
            HStack(spacing: 16) {
                // Sidebar Toggle
                Button(action: { withAnimation { showSidebar.toggle() } }) {
                    Image(systemName: showSidebar ? "sidebar.squares.left" : "sidebar.left")
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)

                // Search
                Button(action: { withAnimation { showSearch.toggle() } }) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)

                // Settings
                Button(action: { withAnimation { showSettings.toggle() } }) {
                    Image(systemName: "textformat.size")
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)

                // Full Screen
                Button(action: { NSApp.keyWindow?.toggleFullScreen(nil) }) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
        .background(Color(NSColor.windowBackgroundColor).opacity(0.9))
    }
}

// MARK: - Page Indicator
struct PageIndicator: View {
    let currentPage: Int
    let totalPages: Int
    let percentage: Double
    let onPageChange: (Int) -> Void

    @State private var isEditing = false
    @State private var editingPage: Double = 0

    var body: some View {
        VStack(spacing: 8) {
            // Progress Bar
            Slider(
                value: Binding(
                    get: { Double(currentPage) },
                    set: { newValue in
                        editingPage = newValue
                        if !isEditing {
                            onPageChange(Int(newValue))
                        }
                    }
                ),
                in: 0...Double(max(totalPages - 1, 1)),
                step: 1
            ) {
                Text("Page")
            } minimumValueLabel: {
                Text("1")
                    .font(.caption)
            } maximumValueLabel: {
                Text("\(totalPages)")
                    .font(.caption)
            }
            .tint(.accentColor)
            .padding(.horizontal)

            // Page Info
            HStack {
                Text("Page \(currentPage + 1) of \(totalPages)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text("\(Int(percentage * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 12)
        .background(Color(NSColor.windowBackgroundColor).opacity(0.9))
    }
}

// MARK: - Reader Settings Panel
struct ReaderSettingsPanel: View {
    @Binding var fontSize: Double
    @Binding var fontFamily: String
    @Binding var lineSpacing: Double
    @Binding var paragraphSpacing: Double
    @Binding var backgroundColor: Color
    @Binding var textColor: Color
    @Binding var isSinglePage: Bool

    @StateObject private var fontManager = FontManager.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Page Mode
                GroupBox("Page Mode") {
                    Picker("Mode", selection: $isSinglePage) {
                        Text("Single Page").tag(true)
                        Text("Double Page").tag(false)
                    }
                    .pickerStyle(.segmented)
                }

                // Font Size
                GroupBox("Font Size") {
                    HStack {
                        Text("A")
                            .font(.system(size: 12))
                        Slider(value: $fontSize, in: 12...32, step: 1)
                        Text("A")
                            .font(.system(size: 20))
                    }
                    Text("\(Int(fontSize))pt")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Font Family
                GroupBox("Font") {
                    Picker("Font", selection: $fontFamily) {
                        ForEach(fontManager.availableFonts, id: \.name) { font in
                            Text(font.displayName).tag(font.name)
                        }
                    }
                }

                // Line Spacing
                GroupBox("Line Spacing") {
                    HStack {
                        Image(systemName: "text.justify.leading")
                            .font(.system(size: 12))
                        Slider(value: $lineSpacing, in: 1.0...3.0, step: 0.1)
                        Image(systemName: "text.justify.leading")
                            .font(.system(size: 16))
                    }
                    Text("\(String(format: "%.1f", lineSpacing))x")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Paragraph Spacing
                GroupBox("Paragraph Spacing") {
                    HStack {
                        Image(systemName: "paragraphspacing")
                            .font(.system(size: 12))
                        Slider(value: $paragraphSpacing, in: 0...24, step: 2)
                        Image(systemName: "paragraphspacing")
                            .font(.system(size: 16))
                    }
                    Text("\(Int(paragraphSpacing))pt")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Background Color
                GroupBox("Background") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                        ForEach(PresetBackgroundColors.backgrounds, id: \.name) { preset in
                            Circle()
                                .fill(preset.color)
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: backgroundColor == preset.color ? 2 : 0)
                                )
                                .onTapGesture {
                                    backgroundColor = preset.color
                                }
                        }
                    }
                }

                // Text Color
                GroupBox("Text Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                        ForEach(PresetBackgroundColors.textColors, id: \.name) { preset in
                            Circle()
                                .fill(preset.color)
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: textColor == preset.color ? 2 : 0)
                                )
                                .onTapGesture {
                                    textColor = preset.color
                                }
                        }
                    }
                }
            }
            .padding()
        }
    }
}
