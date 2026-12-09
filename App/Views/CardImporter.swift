import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import VisionKit

enum ImportSource: Hashable {
    /// The document camera: finds the card's edges and straightens it. Scan the front, then the back.
    case camera
    case photos
    case files
}

extension View {
    /// Presents the camera, Photos or Files picker while `source` is set, and hands back up to
    /// `maxCount` images (downscaled, orientation applied). Files may be images or PDFs (one side per page).
    func cardImporter(source: Binding<ImportSource?>, maxCount: Int, onImages: @escaping ([UIImage]) -> Void) -> some View {
        modifier(CardImporter(source: source, maxCount: maxCount, onImages: onImages))
    }
}

private struct CardImporter: ViewModifier {
    @Binding var source: ImportSource?
    let maxCount: Int
    let onImages: ([UIImage]) -> Void
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var failure: String?

    func body(content: Content) -> some View {
        content
            .fullScreenCover(isPresented: isPresenting(.camera)) {
                DocumentScanner { images in
                    source = nil
                    deliver(images)
                } onCancel: {
                    source = nil
                }
                .ignoresSafeArea()
            }
            .photosPicker(isPresented: isPresenting(.photos), selection: $photoItems,
                          maxSelectionCount: maxCount, selectionBehavior: .ordered, matching: .images)
            .onChange(of: photoItems) { _, items in
                guard !items.isEmpty else { return }
                photoItems = []
                Task {
                    var images: [UIImage] = []
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                            images.append(image)
                        }
                    }
                    if images.isEmpty { failure = "The selected photos couldn't be loaded." } else { deliver(images) }
                }
            }
            .fileImporter(isPresented: isPresenting(.files), allowedContentTypes: [.image, .pdf],
                          allowsMultipleSelection: maxCount > 1) { result in
                switch result {
                case .success(let urls):
                    // Each image file is one side; each page of a PDF is one side, in page order.
                    var images: [UIImage] = []
                    for url in urls where images.count < maxCount {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        guard let data = try? Data(contentsOf: url) else { continue }
                        if UTType(filenameExtension: url.pathExtension)?.conforms(to: .pdf) == true {
                            images += ImageProcessing.pdfPages(data, limit: maxCount - images.count) ?? []
                        } else if let image = UIImage(data: data) {
                            images.append(image)
                        }
                    }
                    if images.isEmpty {
                        failure = "The selected files aren't images or PDFs Card Locker can read. Password-protected PDFs aren't supported."
                    } else {
                        deliver(images)
                    }
                case .failure(let error):
                    failure = error.localizedDescription
                }
            }
            .alert("Couldn't Import", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            } message: {
                Text(failure ?? "")
            }
    }

    private func isPresenting(_ kind: ImportSource) -> Binding<Bool> {
        Binding(get: { source == kind }, set: { if !$0, source == kind { source = nil } })
    }

    private func deliver(_ images: [UIImage]) {
        let prepared = images.prefix(maxCount).map(ImageProcessing.prepared)
        if !prepared.isEmpty { onImages(Array(prepared)) }
    }
}

/// VisionKit's document camera. Each scanned page is one card side.
struct DocumentScanner: UIViewControllerRepresentable {
    static var isAvailable: Bool { VNDocumentCameraViewController.isSupported }

    let onFinish: ([UIImage]) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    @MainActor
    final class Coordinator: NSObject, @preconcurrency VNDocumentCameraViewControllerDelegate {
        let parent: DocumentScanner
        init(parent: DocumentScanner) { self.parent = parent }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            parent.onFinish((0..<scan.pageCount).map { scan.imageOfPage(at: $0) })
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            parent.onCancel()
        }
    }
}
