import SwiftUI

struct WordOverlayView: View {
    let image: UIImage
    let words: [OCRWord]
    let selectedIDs: Set<OCRWord.ID>
    var onToggle: (OCRWord) -> Void
    var onSelectLine: (Int) -> Void
    var onDragSelect: (Set<OCRWord.ID>) -> Void

    @State private var dragBaseSelection: Set<OCRWord.ID> = []
    @State private var dragAccumulated: Set<OCRWord.ID> = []
    @State private var isDragging = false

    var body: some View {
        Image(uiImage: image)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .overlay(
                GeometryReader { geo in
                    ZStack {
                        ForEach(words) { word in
                            shape(for: word)
                                .frame(width: geo.size.width,
                                       height: geo.size.height,
                                       alignment: .topLeading)
                                .onTapGesture { onToggle(word) }
                                .onLongPressGesture(minimumDuration: 0.4) {
                                    onSelectLine(word.lineID)
                                }
                        }
                    }
                    .contentShape(Rectangle())
                    .simultaneousGesture(dragGesture(in: geo.size))
                }
            )
    }

    @ViewBuilder
    private func shape(for word: OCRWord) -> some View {
        WordShape(polygon: word.polygon)
            .fill(fill(for: word).opacity(0.25))
            .overlay(
                WordShape(polygon: word.polygon)
                    .stroke(fill(for: word),
                            lineWidth: selectedIDs.contains(word.id) ? 2 : 1)
            )
            .contentShape(WordShape(polygon: word.polygon))
    }

    private func fill(for word: OCRWord) -> Color {
        selectedIDs.contains(word.id) ? .yellow : .blue
    }

    private func dragGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                if !isDragging {
                    isDragging = true
                    dragBaseSelection = selectedIDs
                    dragAccumulated = []
                }
                guard size.width > 0, size.height > 0 else { return }
                let normalized = CGPoint(
                    x: value.location.x / size.width,
                    y: value.location.y / size.height
                )
                if let word = wordContaining(normalized: normalized) {
                    if !dragAccumulated.contains(word.id) {
                        dragAccumulated.insert(word.id)
                        onDragSelect(dragBaseSelection.union(dragAccumulated))
                    }
                }
            }
            .onEnded { _ in
                isDragging = false
                dragBaseSelection = []
                dragAccumulated = []
            }
    }

    private func wordContaining(normalized point: CGPoint) -> OCRWord? {
        for word in words {
            let path = Path { p in
                guard let first = word.polygon.first else { return }
                p.move(to: first)
                for next in word.polygon.dropFirst() { p.addLine(to: next) }
                p.closeSubpath()
            }
            if path.contains(point) { return word }
        }
        return nil
    }
}

struct WordShape: Shape {
    let polygon: [CGPoint] // normalized 0..1

    func path(in rect: CGRect) -> Path {
        var p = Path()
        guard let first = polygon.first else { return p }
        p.move(to: CGPoint(x: rect.minX + first.x * rect.width,
                           y: rect.minY + first.y * rect.height))
        for point in polygon.dropFirst() {
            p.addLine(to: CGPoint(x: rect.minX + point.x * rect.width,
                                  y: rect.minY + point.y * rect.height))
        }
        p.closeSubpath()
        return p
    }
}
