import SwiftUI

/// Figma `Texture` 이펙트의 손그림 울퉁불퉁한 테두리를 결정적(deterministic) 경로로 재현하는 둥근 사각형 Shape.
public struct WobblyRoundedRectangle: Shape {
  private let cornerRadius: CGFloat
  private let amplitude: CGFloat
  private let wavelength: CGFloat
  private let seed: CGFloat

  public init(
    cornerRadius: CGFloat,
    amplitude: CGFloat = 1.0,
    wavelength: CGFloat = 6.5,
    seed: CGFloat = 1.3
  ) {
    self.cornerRadius = cornerRadius
    self.amplitude = amplitude
    self.wavelength = wavelength
    self.seed = seed
  }

  public func path(in rect: CGRect) -> Path {
    guard rect.width > 0, rect.height > 0 else { return Path() }

    let r = max(0, min(cornerRadius, min(rect.width, rect.height) / 2))
    let samples = samplePerimeter(in: rect, radius: r)
    guard samples.count >= 3 else {
      return RoundedRectangle(cornerRadius: r).path(in: rect)
    }

    var path = Path()
    let count = samples.count
    let firstMid = midpoint(samples[count - 1], samples[0])
    path.move(to: firstMid)

    for index in 0..<count {
      let current = samples[index]
      let next = samples[(index + 1) % count]
      path.addQuadCurve(to: midpoint(current, next), control: current)
    }
    path.closeSubpath()
    return path
  }

  private func samplePerimeter(in rect: CGRect, radius r: CGFloat) -> [CGPoint] {
    let step: CGFloat = 2.5
    var points: [CGPoint] = []
    var distance: CGFloat = 0

    func appendDisplaced(_ point: CGPoint, normal: CGVector) {
      let phase = (distance / max(wavelength, 1)) * 2 * .pi
      let wobble =
        amplitude
        * (0.55 * sin(phase + seed) + 0.30 * sin(phase * 2.37 + seed * 1.7) + 0.15
          * cos(phase * 4.13 + seed * 2.9))
      points.append(
        CGPoint(
          x: point.x + normal.dx * wobble,
          y: point.y + normal.dy * wobble
        )
      )
    }

    func appendLine(from start: CGPoint, to end: CGPoint, normal: CGVector) {
      let length = hypot(end.x - start.x, end.y - start.y)
      guard length > 0 else { return }
      let segments = max(1, Int(ceil(length / step)))
      for i in 0..<segments {
        let t = CGFloat(i) / CGFloat(segments)
        let p = CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t)
        appendDisplaced(p, normal: normal)
        distance += length / CGFloat(segments)
      }
    }

    func appendArc(center: CGPoint, startAngle: CGFloat, endAngle: CGFloat) {
      let arcLength = abs(endAngle - startAngle) * r
      guard arcLength > 0 else { return }
      let segments = max(2, Int(ceil(arcLength / step)))
      for i in 0..<segments {
        let t = CGFloat(i) / CGFloat(segments)
        let angle = startAngle + (endAngle - startAngle) * t
        let nx = cos(angle)
        let ny = sin(angle)
        let p = CGPoint(x: center.x + nx * r, y: center.y + ny * r)
        appendDisplaced(p, normal: CGVector(dx: nx, dy: ny))
        distance += arcLength / CGFloat(segments)
      }
    }

    // Top edge (left -> right)
    appendLine(
      from: CGPoint(x: rect.minX + r, y: rect.minY),
      to: CGPoint(x: rect.maxX - r, y: rect.minY),
      normal: CGVector(dx: 0, dy: -1)
    )
    // Top-right arc
    appendArc(
      center: CGPoint(x: rect.maxX - r, y: rect.minY + r),
      startAngle: -.pi / 2,
      endAngle: 0
    )
    // Right edge (top -> bottom)
    appendLine(
      from: CGPoint(x: rect.maxX, y: rect.minY + r),
      to: CGPoint(x: rect.maxX, y: rect.maxY - r),
      normal: CGVector(dx: 1, dy: 0)
    )
    // Bottom-right arc
    appendArc(
      center: CGPoint(x: rect.maxX - r, y: rect.maxY - r),
      startAngle: 0,
      endAngle: .pi / 2
    )
    // Bottom edge (right -> left)
    appendLine(
      from: CGPoint(x: rect.maxX - r, y: rect.maxY),
      to: CGPoint(x: rect.minX + r, y: rect.maxY),
      normal: CGVector(dx: 0, dy: 1)
    )
    // Bottom-left arc
    appendArc(
      center: CGPoint(x: rect.minX + r, y: rect.maxY - r),
      startAngle: .pi / 2,
      endAngle: .pi
    )
    // Left edge (bottom -> top)
    appendLine(
      from: CGPoint(x: rect.minX, y: rect.maxY - r),
      to: CGPoint(x: rect.minX, y: rect.minY + r),
      normal: CGVector(dx: -1, dy: 0)
    )
    // Top-left arc
    appendArc(
      center: CGPoint(x: rect.minX + r, y: rect.minY + r),
      startAngle: .pi,
      endAngle: 1.5 * .pi
    )

    return points
  }

  private func midpoint(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
    CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
  }
}
