import SwiftUI
import AppKit

struct ContentView: View {
    @State private var selectedFiles: [URL] = []
    @State private var outputFolder: URL?
    @State private var isProcessing = false
    @State private var status = "Choose one or more scanned PDFs to invert."
    @State private var progressText = ""
    @State private var contrast: Double = 1.2

        var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("PDF Darkifier")
                .font(.title2.bold())

            Text("Designed for scanned-image PDFs (like sheet music): light tones become dark, dark tones become light.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Button("Select PDFs") {
                    pickPDFs()
                }
                .disabled(isProcessing)

                Button("Select Output Folder") {
                    pickOutputFolder()
                }
                .disabled(isProcessing)

                Button("Convert") {
                    convertFiles()
                }
                .disabled(isProcessing || selectedFiles.isEmpty)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Contrast: \(contrast, specifier: "%.2f")")
                Slider(value: $contrast, in: 1.0...2.0, step: 0.05)
                    .disabled(isProcessing)
            }

            if !selectedFiles.isEmpty {
                Text("Selected PDFs (\(selectedFiles.count))")
                    .font(.headline)
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(selectedFiles, id: \.path) { file in
                            Text(file.lastPathComponent)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: 120)
                .padding(8)
                .background(Color(nsColor: .textBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            Text("Output: \(outputFolder?.path ?? "same folder as source PDF")")
                .font(.footnote)

            if !progressText.isEmpty {
                Text(progressText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Text(status)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(width: 620)
    }

    private func pickPDFs() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        if panel.runModal() == .OK {
            selectedFiles = panel.urls
            status = "Ready to convert \(selectedFiles.count) file(s)."
        }
    }

    private func pickOutputFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK {
            outputFolder = panel.url
        }
    }

    private func convertFiles() {
        isProcessing = true
        progressText = ""
        status = "Converting..."

        let files = selectedFiles
        let output = outputFolder
        let selectedContrast = Float(contrast)
        let processor = PDFProcessor()

        Task.detached {
            do {
                for (index, inputURL) in files.enumerated() {
                    await MainActor.run {
                        progressText = "File \(index + 1)/\(files.count): \(inputURL.lastPathComponent)"
                    }

                    let destinationFolder = output ?? inputURL.deletingLastPathComponent()
                    let outputName = inputURL.deletingPathExtension().lastPathComponent + "_dark.pdf"
                    let outputURL = destinationFolder.appendingPathComponent(outputName)

                    try processor.makeDarkModePDF(
                        inputURL: inputURL,
                        outputURL: outputURL,
                        contrast: selectedContrast,
                        renderDPI: 220
                    ) { pageIndex, totalPages in
                        Task { @MainActor in
                            progressText = "File \(index + 1)/\(files.count): \(inputURL.lastPathComponent) | page \(pageIndex)/\(totalPages)"
                        }
                    }
                }

                await MainActor.run {
                    status = "Done. Converted \(files.count) file(s)."
                    progressText = ""
                    isProcessing = false
                }
            } catch {
                await MainActor.run {
                    status = "Failed: \(error.localizedDescription)"
                    isProcessing = false
                }
            }
        }
    }
}
