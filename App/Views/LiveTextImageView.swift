import SwiftUI
import VisionKit

/// The text iOS recognized in the picture on screen, and what the user has selected of it.
@MainActor @Observable
final class LiveTextState {
    enum Phase { case reading, ready, noText, unavailable }

    var phase = Phase.reading
    var allText = ""
    var selectedText = ""
}

/// A picture that zooms and pans, with its text selectable (Live Text). Recognition runs on the device.
struct LiveTextImageView: UIViewRepresentable {
    let image: UIImage
    let label: String
    let state: LiveTextState

    func makeCoordinator() -> Coordinator { Coordinator(state: state) }

    func makeUIView(context: Context) -> ZoomingImageView {
        let view = ZoomingImageView(image: image)
        view.imageView.isAccessibilityElement = true
        view.imageView.accessibilityLabel = label
        view.imageView.accessibilityTraits = .image
        context.coordinator.attach(to: view, image: image)
        return view
    }

    func updateUIView(_ view: ZoomingImageView, context: Context) {}

    static func dismantleUIView(_ view: ZoomingImageView, coordinator: Coordinator) { coordinator.stop() }

    @MainActor
    final class Coordinator: NSObject, ImageAnalysisInteractionDelegate, UIGestureRecognizerDelegate {
        private let state: LiveTextState
        private let interaction = ImageAnalysisInteraction()
        private weak var view: ZoomingImageView?
        private var analysis: Task<Void, Never>?

        init(state: LiveTextState) { self.state = state }

        func attach(to view: ZoomingImageView, image: UIImage) {
            self.view = view
            let doubleTap = UITapGestureRecognizer(target: self, action: #selector(toggleZoom))
            doubleTap.numberOfTapsRequired = 2
            doubleTap.delegate = self
            view.addGestureRecognizer(doubleTap)

            guard ImageAnalyzer.isSupported else {
                state.phase = .unavailable
                return
            }
            interaction.delegate = self
            // Text only: no links, phone numbers or Visual Look Up on a card.
            interaction.preferredInteractionTypes = .textSelection
            interaction.isSupplementaryInterfaceHidden = true
            view.imageView.addInteraction(interaction)
            NotificationCenter.default.addObserver(self, selector: #selector(clipboardChanged),
                                                   name: UIPasteboard.changedNotification, object: UIPasteboard.general)
            analysis = Task { [weak self] in
                let result = try? await ImageAnalyzer().analyze(image, configuration: .init(.text))
                guard let self, !Task.isCancelled else { return }
                guard let result else {
                    self.state.phase = .unavailable
                    return
                }
                self.interaction.analysis = result
                self.interaction.preferredInteractionTypes = .textSelection
                self.state.allText = result.transcript
                self.state.phase = result.transcript.isEmpty ? .noText : .ready
            }
        }

        func stop() {
            analysis?.cancel()
            NotificationCenter.default.removeObserver(self)
        }

        func textSelectionDidChange(_ interaction: ImageAnalysisInteraction) {
            state.selectedText = interaction.selectedText
        }

        /// Copy in the system's selection menu makes an ordinary copy: replace it with one that stays
        /// on this device and expires.
        @objc private func clipboardChanged() {
            guard !SecureClipboard.isWriting else { return }
            let text = interaction.selectedText
            guard !text.isEmpty else { return }
            SecureClipboard.copy(text)
        }

        @objc private func toggleZoom(_ tap: UITapGestureRecognizer) {
            view?.toggleZoom(at: tap.location(in: view?.imageView))
        }

        /// A double tap on text selects a word; anywhere else it zooms.
        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let view, interaction.view != nil else { return true }
            return !interaction.hasText(at: gesture.location(in: view.imageView))
        }

        func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }
    }
}

/// Fits the picture to the view, and pinches up to 5x.
final class ZoomingImageView: UIScrollView, UIScrollViewDelegate {
    let imageView: UIImageView
    private var fittedSize = CGSize.zero

    init(image: UIImage) {
        imageView = UIImageView(image: image)
        super.init(frame: .zero)
        imageView.isUserInteractionEnabled = true
        addSubview(imageView)
        delegate = self
        maximumZoomScale = 5
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        if bounds.size != fittedSize, let image = imageView.image, image.size.width > 0, image.size.height > 0 {
            fittedSize = bounds.size
            zoomScale = 1
            let scale = min(bounds.width / image.size.width, bounds.height / image.size.height)
            imageView.frame = CGRect(x: 0, y: 0, width: image.size.width * scale, height: image.size.height * scale)
            contentSize = imageView.frame.size
        }
        center()
    }

    func toggleZoom(at point: CGPoint) {
        guard zoomScale <= 1 else { return setZoomScale(1, animated: true) }
        let size = CGSize(width: bounds.width / 2.5, height: bounds.height / 2.5)
        zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), animated: true)
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }

    func scrollViewDidZoom(_ scrollView: UIScrollView) { center() }

    private func center() {
        let x = max(0, (bounds.width - contentSize.width) / 2)
        let y = max(0, (bounds.height - contentSize.height) / 2)
        let inset = UIEdgeInsets(top: y, left: x, bottom: y, right: x)
        if contentInset != inset { contentInset = inset }
    }
}
