import UIKit

extension UIImage {
    /// Returns a copy whose pixel grid is already upright (`imageOrientation == .up`).
    /// Azure OCR coordinates reference the upright orientation, so normalizing to `.up`
    /// before sending + displaying keeps the overlay aligned with the text.
    func normalizedOrientation() -> UIImage {
        if imageOrientation == .up { return self }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
