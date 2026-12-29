import AppKit
import Vision

enum TextRecognition {
    static func recognize(_ image: CGImage, request: VNRecognizeTextRequest = VNRecognizeTextRequest()) throws -> String {
        request.recognitionLevel = .accurate
        let supported = try request.supportedRecognitionLanguages()
        request.recognitionLanguages = ["zh-Hans", "zh-Hant", "en-US"].filter(supported.contains)
        request.automaticallyDetectsLanguage = true
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @MainActor static func present(_ text: String) {
        guard !text.isEmpty else {
            Exporter.presentError("未识别到文字", "请重新框选清晰的文字区域。")
            return
        }
        let alert = NSAlert()
        alert.messageText = "识别结果"
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 420, height: 220))
        scroll.hasVerticalScroller = true
        let view = NSTextView(frame: scroll.contentView.bounds)
        view.isRichText = false
        view.font = .systemFont(ofSize: 14)
        view.isVerticallyResizable = true
        view.autoresizingMask = [.width]
        view.string = text
        scroll.documentView = view
        alert.accessoryView = scroll
        alert.addButton(withTitle: "复制全部")
        alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(view.string, forType: .string)
        }
    }
}

@MainActor
final class RecognitionProgress: NSObject {
    private let request = VNRecognizeTextRequest()
    private let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 300, height: 68),
                                styleMask: [.titled], backing: .buffered, defer: false)
    private var completion: (() -> Void)?

    func start(_ image: CGImage, completion: @escaping () -> Void) {
        self.completion = completion
        panel.title = "SnapLite"
        panel.level = .floating
        let spinner = NSProgressIndicator(frame: NSRect(x: 18, y: 24, width: 20, height: 20))
        spinner.style = .spinning
        spinner.startAnimation(nil)
        let label = NSTextField(labelWithString: "正在本机识别文字…")
        label.setFrameOrigin(NSPoint(x: 48, y: 25))
        let cancel = NSButton(title: "取消", target: self, action: #selector(stop))
        cancel.frame = NSRect(x: 206, y: 18, width: 80, height: 32)
        cancel.keyEquivalent = "\u{1b}"
        for view in [spinner, label, cancel] as [NSView] { panel.contentView?.addSubview(view) }
        panel.center()
        panel.makeKeyAndOrderFront(nil)

        Task { [request] in
            let result = await Task.detached(priority: .userInitiated) {
                try TextRecognition.recognize(image, request: request)
            }.result
            guard let done = self.completion else { return }
            self.completion = nil
            self.panel.orderOut(nil)
            NSApp.activate(ignoringOtherApps: true)
            switch result {
            case .success(let text): TextRecognition.present(text)
            case .failure(let error): Exporter.presentError("文字识别失败", error.localizedDescription)
            }
            done()
        }
    }

    @objc private func stop() {
        panel.orderOut(nil)
        request.cancel()
        completion?()
        completion = nil
    }
}
