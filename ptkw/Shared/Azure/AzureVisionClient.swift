import Foundation
import UIKit

struct OCRWord: Identifiable, Equatable, Hashable {
    let id: UUID
    let text: String
    /// Polygon in normalized image coordinates (0..1). Typically 4 points.
    let polygon: [CGPoint]
    let lineID: Int

    init(id: UUID = UUID(), text: String, polygon: [CGPoint], lineID: Int) {
        self.id = id
        self.text = text
        self.polygon = polygon
        self.lineID = lineID
    }
}

struct OCRResult: Equatable {
    let words: [OCRWord]
    let imageSize: CGSize
}

protocol VisionClient: Sendable {
    func read(image: UIImage) async throws -> OCRResult
}

actor AzureVisionClient: VisionClient {
    private let endpoint: String
    private let key: String
    private let session: URLSession

    init(endpoint: String = AzureConfig.visionEndpoint,
         key: String = AzureConfig.visionKey,
         session: URLSession = .shared) {
        self.endpoint = endpoint
        self.key = key
        self.session = session
    }

    func read(image: UIImage) async throws -> OCRResult {
        guard !endpoint.isEmpty, !key.isEmpty else {
            throw AzureError.missingConfig("AZURE_VISION_ENDPOINT/KEY")
        }
        guard let data = image.jpegData(compressionQuality: 0.85) else {
            throw AzureError.ocrEmpty
        }

        let url = URL(string: "\(endpoint)/computervision/imageanalysis:analyze?api-version=2024-02-01&features=read&language=pt")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(key, forHTTPHeaderField: "Ocp-Apim-Subscription-Key")
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        request.httpBody = data

        let (body, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw AzureError.decoding("no HTTPURLResponse")
        }
        guard (200..<300).contains(http.statusCode) else {
            let msg = String(data: body, encoding: .utf8) ?? ""
            throw AzureError.http(status: http.statusCode, body: msg)
        }

        // Azure returns coordinates in the JPEG's pixel grid, which matches `cgImage`
        // dimensions, not `UIImage.size` (the latter is in points on retina images).
        let pixelSize: CGSize
        if let cg = image.cgImage {
            pixelSize = CGSize(width: cg.width, height: cg.height)
        } else {
            pixelSize = image.size
        }
        return try Self.parse(body: body, imageSize: pixelSize)
    }

    // MARK: - Parsing (exposed for tests)

    static func parse(body: Data, imageSize: CGSize) throws -> OCRResult {
        let decoded: ImageAnalysisResponse
        do {
            decoded = try JSONDecoder().decode(ImageAnalysisResponse.self, from: body)
        } catch {
            throw AzureError.decoding(String(describing: error))
        }

        let w = imageSize.width
        let h = imageSize.height
        guard w > 0, h > 0 else {
            throw AzureError.decoding("image size is zero")
        }

        var words: [OCRWord] = []
        var nextLineID = 0
        let blocks = decoded.readResult?.blocks ?? []
        for block in blocks {
            for line in block.lines {
                let lineID = nextLineID
                nextLineID += 1
                for word in line.words {
                    let polygon = word.boundingPolygon.map { CGPoint(x: $0.x / w, y: $0.y / h) }
                    words.append(OCRWord(text: word.text, polygon: polygon, lineID: lineID))
                }
            }
        }
        return OCRResult(words: words, imageSize: imageSize)
    }

    // MARK: - Wire format

    private struct ImageAnalysisResponse: Decodable {
        let readResult: ReadResult?
    }
    private struct ReadResult: Decodable {
        let blocks: [Block]
    }
    private struct Block: Decodable {
        let lines: [Line]
    }
    private struct Line: Decodable {
        let text: String
        let words: [Word]
    }
    private struct Word: Decodable {
        let text: String
        let boundingPolygon: [Point]
        let confidence: Double?
    }
    private struct Point: Decodable {
        let x: CGFloat
        let y: CGFloat
    }
}
