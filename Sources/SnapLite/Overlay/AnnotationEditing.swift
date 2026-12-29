import AppKit

extension Annotation {
    var editBounds: CGRect {
        switch kind {
        case .number:
            return CGRect(origin: start, size: .zero).insetBy(dx: -fontSize * 0.8, dy: -fontSize * 0.8)
        case .text:
            let size = (text as NSString).size(withAttributes: AnnotationRenderer.textAttributes(color: color, size: fontSize))
            return CGRect(origin: start, size: size)
        case .pen:
            return points.reduce(rect) { $0.union(CGRect(origin: $1, size: .zero)) }
        default: return rect
        }
    }

    func contains(_ p: CGPoint) -> Bool {
        let tolerance = 5 + lineWidth / 2
        guard editBounds.insetBy(dx: -tolerance, dy: -tolerance).contains(p) else { return false }
        switch kind {
        case .rect: return !rect.insetBy(dx: tolerance, dy: tolerance).contains(p)
        case .arrow, .pen:
            let path = CGMutablePath()
            path.addLines(between: kind == .pen ? points : [start, end])
            return path.copy(strokingWithWidth: tolerance * 2, lineCap: .round, lineJoin: .round, miterLimit: 10).contains(p)
        default: return true
        }
    }

    var handles: [CGPoint] {
        switch kind {
        case .arrow: return [start, end]
        case .rect, .mosaic, .pen:
            let b = editBounds
            return [CGPoint(x: b.minX, y: b.minY), CGPoint(x: b.maxX, y: b.minY),
                    CGPoint(x: b.maxX, y: b.maxY), CGPoint(x: b.minX, y: b.maxY)]
        default: return []
        }
    }

    func drawSelection() {
        NSColor.systemBlue.setStroke()
        let outline = NSBezierPath(rect: editBounds.insetBy(dx: -3, dy: -3))
        outline.setLineDash([4, 3], count: 2, phase: 0)
        outline.stroke()
        NSColor.white.setFill()
        for point in handles {
            let knob = NSBezierPath(ovalIn: CGRect(origin: point, size: .zero).insetBy(dx: -4, dy: -4))
            knob.fill()
            knob.stroke()
        }
    }

    func dragged(from origin: CGPoint, to p: CGPoint, handle: Int?, in area: CGRect) -> Annotation {
        var result = self
        let b = editBounds
        let transform: (CGPoint) -> CGPoint
        if let handle {
            let target = CGPoint(x: min(area.maxX, max(area.minX, p.x)), y: min(area.maxY, max(area.minY, p.y)))
            if kind == .arrow {
                if handle == 0 { result.start = target } else { result.end = target }
                return result
            }
            let anchor = handles[(handle + 2) % 4]
            let corner = handles[handle]
            let sx = b.width > 0 ? (target.x - anchor.x) / (corner.x - anchor.x) : 1
            let sy = b.height > 0 ? (target.y - anchor.y) / (corner.y - anchor.y) : 1
            transform = { CGPoint(x: anchor.x + ($0.x - anchor.x) * sx, y: anchor.y + ($0.y - anchor.y) * sy) }
        } else {
            let dx = min(area.maxX - b.maxX, max(area.minX - b.minX, p.x - origin.x))
            let dy = min(area.maxY - b.maxY, max(area.minY - b.minY, p.y - origin.y))
            transform = { CGPoint(x: $0.x + dx, y: $0.y + dy) }
        }
        result.start = transform(start)
        result.end = transform(end)
        result.points = points.map(transform)
        return result
    }
}
