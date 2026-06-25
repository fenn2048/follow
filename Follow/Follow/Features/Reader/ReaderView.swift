import SwiftUI

// MARK: - Reader View
struct ReaderView: View {
    let book: Book
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel: ReaderViewModel

    @State private var showSidebar = false
    @State private var showSearch = false
    @State private var showSettings = false
    @State private var showUI = true

    init(book: Book) {
        self.book = book
        _viewModel = StateObject(wrappedValue: ReaderViewModel(book: book))
    }

    var body: some View {
        ZStack {
            // Main content
            viewModel.readerBackgroundColor
                .ignoresSafeArea()

            readerContent
                .padding(.horizontal, appState.isSidebarVisible ? 40 : 80)

            // Overlays
            VStack(spacing: 0) {
                if showUI {
                    ReaderToolbar(
                        book: book,
                        showSidebar: $showSidebar,
                        showSearch: $showSearch,
                        showSettings: $showSettings
                    )
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                Spacer()

                if showUI {
                    PageIndicator(
                        currentPage: viewModel.currentPage,
                        totalPages: viewModel.totalPages,
                        percentage: viewModel.progressPercentage,
                        onPageChange: { viewModel.goToPage($0) }
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }

            // Sidebar overlay
            if showSidebar {
                HStack(spacing: 0) {
                    TOCView(book: book, viewModel: viewModel)
                        .frame(width: 300)
                        .background(viewModel.readerBackgroundColor)
                        .shadow(color: .black.opacity(0.1), radius: 20, x: 10)
                        .transition(.move(edge: .leading))

                    Color.black.opacity(0.01)
                        .onTapGesture {
                            withAnimation(.springResponse) {
                                showSidebar = false
                            }
                        }

                    Spacer()
                }
                .ignoresSafeArea()
            }

            // Settings Popover
            if showSettings {
                VStack {
                    HStack {
                        Spacer()
                        ReaderSettingsPanel(
                            fontSize: $viewModel.fontSize,
                            fontFamily: $viewModel.fontFamily,
                            lineSpacing: $viewModel.lineSpacing,
                            paragraphSpacing: $viewModel.paragraphSpacing,
                            backgroundColor: $viewModel.readerBackgroundColor,
                            textColor: $viewModel.readerTextColor,
                            isSinglePage: $viewModel.isSinglePage
                        )
                        .frame(width: 320, height: 480)
                        .background(Color.followSurface)
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.1), radius: 20, y: 10)
                        .padding(.top, 60)
                        .padding(.trailing, 20)
                    }
                    Spacer()
                }
            }
        }
        .onAppear {
            viewModel.loadLastReadingPosition()
            // Auto hide UI after 3 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation {
                    showUI = false
                }
            }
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
            withAnimation(.springResponse) {
                showUI.toggle()
                if showSettings { showSettings = false }
                if showSidebar { showSidebar = false }
            }
        }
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
            Button(action: { withAnimation { appState.selectedBook = nil } }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.followInk)
            }
            .buttonStyle(.plain)
            .padding(12)

            Spacer()

            // Center Title
            Text(book.wrappedTitle)
                .font(.custom("Inter", size: 14).weight(.medium))
                .foregroundColor(.followInk)
                .lineLimit(1)

            Spacer()

            // Toolbar Buttons
            HStack(spacing: 20) {
                Button(action: { withAnimation(.springResponse) { showSidebar.toggle() } }) {
                    Image(systemName: "list.bullet")
                }
                .buttonStyle(.plain)

                Button(action: { withAnimation(.springResponse) { showSearch.toggle() } }) {
                    Image(systemName: "magnifyingglass")
                }
                .buttonStyle(.plain)

                Button(action: { withAnimation(.springResponse) { showSettings.toggle() } }) {
                    Image(systemName: "textformat")
                }
                .buttonStyle(.plain)
            }
            .foregroundColor(.followInk)
            .padding(.trailing, 20)
        }
        .frame(height: 52)
        .background(Color.followBackground.opacity(0.95))
        .overlay(
            Rectangle()
                .fill(Color.followSurface)
                .frame(height: 1),
            alignment: .bottom
        )
    }
}

// MARK: - Page Indicator
struct PageIndicator: View {
    let currentPage: Int
    let totalPages: Int
    let percentage: Double
    let onPageChange: (Int) -> Void

    var body: some View {
        VStack(spacing: 8) {
            // Minimalist Progress Bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.followSurface)
                        .frame(height: 4)

                    Rectangle()
                        .fill(Color.followAccent)
                        .frame(width: geo.size.width * CGFloat(percentage), height: 4)
                }
                .cornerRadius(2)
            }
            .frame(height: 4)
            .padding(.horizontal, 40)

            // Page Info
            HStack {
                Text("\(currentPage + 1) / \(totalPages)")
                    .font(.custom("Inter", size: 12))
                    .foregroundColor(.followSecondaryText)

                Spacer()

                Text("\(Int(percentage * 100))%")
                    .font(.custom("Inter", size: 12))
                    .foregroundColor(.followSecondaryText)
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 12)
        }
        .background(Color.followBackground.opacity(0.95))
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
        VStack(alignment: .leading, spacing: 24) {
            Text("Appearance")
                .font(.custom("Inter", size: 16).weight(.bold))
                .foregroundColor(.followInk)

            // Layout Mode
            VStack(alignment: .leading, spacing: 10) {
                Text("LAYOUT")
                    .font(.custom("Inter", size: 11).weight(.semibold))
                    .foregroundColor(.followSecondaryText)

                Picker("", selection: $isSinglePage) {
                    Text("Single Page").tag(true)
                    Text("Dual Page").tag(false)
                }
                .pickerStyle(.segmented)
            }

            // Typography
            VStack(alignment: .leading, spacing: 16) {
                Text("TYPOGRAPHY")
                    .font(.custom("Inter", size: 11).weight(.semibold))
                    .foregroundColor(.followSecondaryText)

                // Font Family
                Picker("Font", selection: $fontFamily) {
                    ForEach(fontManager.availableFonts, id: \.name) { font in
                        Text(font.displayName).tag(font.name)
                    }
                }

                // Font Size
                HStack {
                    Image(systemName: "textformat.size.smaller")
                    Slider(value: $fontSize, in: 12...32, step: 1)
                    Image(systemName: "textformat.size.larger")
                }
                .foregroundColor(.followSecondaryText)
            }

            // Theme
            VStack(alignment: .leading, spacing: 12) {
                Text("THEME")
                    .font(.custom("Inter", size: 11).weight(.semibold))
                    .foregroundColor(.followSecondaryText)

                HStack(spacing: 12) {
                    ForEach(PresetBackgroundColors.backgrounds.prefix(4), id: \.name) { preset in
                        Circle()
                            .fill(preset.color)
                            .frame(width: 32, height: 32)
                            .overlay(
                                Circle()
                                    .stroke(Color.followAccent, lineWidth: backgroundColor == preset.color ? 2 : 0)
                            )
                            .onTapGesture {
                                withAnimation {
                                    backgroundColor = preset.color
                                    // Update text color based on background
                                    if preset.name == "Dark" || preset.name == "Black" {
                                        textColor = Color(hex: "E5E2E1")
                                    } else {
                                        textColor = Color(hex: "1A1A1A")
                                    }
                                }
                            }
                    }
                }
            }

            Spacer()
        }
        .padding(24)
    }
}
