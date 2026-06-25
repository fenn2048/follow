import SwiftUI
import WebKit

// MARK: - EPUB Reader View
struct EPUBReaderView: View {
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        if viewModel.isLoading {
            loadingView
        } else {
            epubWebView
        }
    }

    // MARK: - Loading View
    private var loadingView: some View {
        VStack {
            ProgressView()
                .progressViewStyle(.circular)
            Text("Loading EPUB...")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - EPUB WebView
    private var epubWebView: some View {
        EPUBWebView(
            htmlContent: viewModel.epubContent,
            fontSize: viewModel.fontSize,
            fontFamily: viewModel.fontFamily,
            lineSpacing: viewModel.lineSpacing,
            backgroundColor: viewModel.readerBackgroundColor,
            textColor: viewModel.readerTextColor,
            onPageChange: { page in
                viewModel.currentPage = page
                viewModel.saveReadingProgress()
            }
        )
    }
}

// MARK: - EPUB WebView (AppKit Bridge)
struct EPUBWebView: NSViewRepresentable {
    let htmlContent: String
    let fontSize: Double
    let fontFamily: String
    let lineSpacing: Double
    let backgroundColor: Color
    let textColor: Color
    let onPageChange: (Int) -> Void

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.preferences.setValue(true, forKey: "developerExtrasEnabled")

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator

        // Enable magnification
        webView.allowsMagnification = true

        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        let styledHTML = wrapHTMLWithStyle(htmlContent)
        webView.loadHTMLString(styledHTML, baseURL: nil)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    // MARK: - HTML Styling
    private func wrapHTMLWithStyle(_ html: String) -> String {
        let bgColor = backgroundColor.toHex()
        let fgColor = textColor.toHex()

        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <style>
                body {
                    font-family: \(fontFamily == "System" ? "-apple-system, BlinkMacSystemFont, sans-serif" : "'\(fontFamily)', serif");
                    font-size: \(fontSize)px;
                    line-height: \(lineSpacing);
                    color: #\(fgColor);
                    background-color: #\(bgColor);
                    padding: 20px 40px;
                    max-width: 800px;
                    margin: 0 auto;
                    -webkit-text-size-adjust: none;
                }
                p {
                    margin-bottom: \(fontSize * 0.5)px;
                }
                h1, h2, h3, h4, h5, h6 {
                    margin-top: 1.5em;
                    margin-bottom: 0.5em;
                }
                img {
                    max-width: 100%;
                    height: auto;
                }
                .highlight-yellow { background-color: rgba(255, 235, 59, 0.4); }
                .highlight-green { background-color: rgba(76, 175, 80, 0.4); }
                .highlight-blue { background-color: rgba(33, 150, 243, 0.4); }
                .highlight-pink { background-color: rgba(233, 30, 99, 0.4); }
                .highlight-purple { background-color: rgba(156, 39, 176, 0.4); }
            </style>
        </head>
        <body>
            \(html)
            <script>
                // Handle text selection for highlighting
                document.addEventListener('mouseup', function() {
                    const selection = window.getSelection();
                    if (selection.toString().trim().length > 0) {
                        window.webkit.messageHandlers.textSelected.postMessage(selection.toString());
                    }
                });

                // Handle page navigation
                document.addEventListener('click', function(e) {
                    const x = e.clientX;
                    const width = window.innerWidth;
                    if (x < width / 3) {
                        window.webkit.messageHandlers.navigate.postMessage('previous');
                    } else if (x > width * 2 / 3) {
                        window.webkit.messageHandlers.navigate.postMessage('next');
                    }
                });
            </script>
        </body>
        </html>
        """
    }

    // MARK: - Coordinator
    class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var parent: EPUBWebView

        init(_ parent: EPUBWebView) {
            self.parent = parent
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Page loaded
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.navigationType == .linkActivated {
                // Handle link clicks
                decisionHandler(.cancel)
            } else {
                decisionHandler(.allow)
            }
        }
    }
}

// MARK: - Color Extension
extension Color {
    func toHex() -> String {
        guard let components = NSColor(self).usingColorSpace(.sRGB)?.components else {
            return "000000"
        }

        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)

        return String(format: "%02X%02X%02X", r, g, b)
    }
}
