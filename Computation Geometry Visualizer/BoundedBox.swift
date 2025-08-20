//
//  BoundedBox.swift
//  Computation Geometry Visualizer
//
//  Created by Saif Khattak on 2025-08-20.
//
import Foundation
import SwiftUICore

extension CGRect {
    func draw(_ ctx: GraphicsContext) {
        ctx.stroke(Path(self), with: .color(.green), lineWidth: 1)
    }
}
struct BoundedBoxSolution {
    let problem: BoundedBoxInput
    let distance: CGFloat
    let diangles: (CGFloat, CGFloat, CGFloat, CGFloat)
    
    public func draw(_ ctx: GraphicsContext, color: Color = .blue) {
        var solutionLine = Path()
        let target = problem.pos + Vec(length: distance, angle: problem.angle)
        solutionLine.move(to: problem.pos)
        solutionLine.addLine(to: target)
        ctx.stroke(solutionLine, with: .color(color), lineWidth: 1)
    }
}

// TODO in principle, should all problem inputs be variable?
// is there ever a reason to make one immutable?
// for bounded box it makes sense we only care about varying
// angle
struct BoundedBoxInput {
    var box: CGRect
    var pos: CGPoint
    var angle: CGFloat
    // TODO from ->in -> at makes more sense
    init(in box: CGRect, from pos: CGPoint, at angle: CGFloat) {
        self.box = box
        self.pos = pos
        self.angle = angle
    }
    
    // TODO swiftier way to do this
    // 1. just call it with, and param name angle
    func withAngle(_ newAngle: CGFloat) -> BoundedBoxInput {
        return BoundedBoxInput(in: box, from: pos, at: newAngle)
    }
    
    public func draw(_ ctx: GraphicsContext) {
        let r = 5.0
        box.draw(ctx)
        ctx.fill(Path(
            ellipseIn:
                CGRect(
                    origin: CGPoint(x:pos.x - r/2, y: pos.y - r/2),
                    size: CGSize(width:r, height: r))),
            with: .color(.red));
    }
}

struct BoundedBoxSolver {
    // TODO how to separate the rendering of this problem from its implementation?
    // probably return a struct with all relevant fields and then implement a renderer! can we make that generic?
    public static func solve(for problem: BoundedBoxInput) -> BoundedBoxSolution {
        
        let (box, pos, angle) = (problem.box, problem.pos, problem.angle)
        // given we are at cgPos, and shooting a ray at angle theta,
        // what is the distance to the bounding box?
        let dX_MAX = box.maxX - pos.x
        let dX_MIN = pos.x - box.minX
        let dY_MAX = box.maxY - pos.y
        let dY_MIN = pos.y - box.minY
        
        
        /*
         minX,minY                    maxX, minY
         +-----------------------------+
         |             ↑ dY_MIN        |
         |             |               |
         |← dX_MIN   * P(x,y)  dX_MAX →|
         |             |               |
         |             ↓ dY_MAX        |
         +-----------------------------+
         minX,maxY                  maxX, maxY
         
         the following are true:
         tan(u1) = dY_MIN/dX_MAX
         tan(u2 - pi/2) = dX_MIN/dY_MIN
         tan(u3 - pi) = dY_MAX/dX_MIN
         tan(u4 - 3pi/2) = dX_MAX/dY_MAX
         */
        
        /*
         This partitions the space into 4 regions
         0 < u < u1 OR u4 < u < 2pi => r = dX_MAX/cos(u)
         u1 < u < u2 =>                r = dY_MIN/sin(u)
         u2 < u < u3 =>                r = -dX_MIN/cos(u)
         u3 < u < u4 =>                r = -dY_MAX/sin(u)
         */
        
        // TODO may need to correct these
        let u1 = atan(dY_MIN/dX_MAX)
        let u2 = atan(dX_MIN/dY_MIN) + CGFloat.pi / 2
        let u3 = atan(dY_MAX/dX_MIN) + CGFloat.pi
        let u4 = atan(dX_MAX/dY_MAX) + 3 * CGFloat.pi / 2
        
        let cosAngle = cos(angle)
        let sinAngle = sin(angle)
        
        
        let diangles = (u1, u2, u3, u4)
        
        let dist = switch angle {
        case 0..<u1, u4..<2*CGFloat.pi:
             dX_MAX / cosAngle
        case u1..<u2:
             dY_MIN / sinAngle
        case u2..<u3:
             -dX_MIN / cosAngle
        case u3..<u4:
             -dY_MAX / sinAngle
        default:
            preconditionFailure("angle out of range")
        }
        
        return BoundedBoxSolution(
            problem: problem,
            distance: dist,
            diangles: diangles)
    }
}
