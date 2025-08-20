//
//  Polygon.swift
//  Computation Geometry Visualizer
//
//  Created by Saif Khattak on 2025-08-17.
//
import GameKit
import SwiftUICore

struct Vec {
    let length: CGFloat
    let angle:  CGFloat
}

extension CGPoint {
    static func + (lhs: CGPoint, rhs: Vec) -> CGPoint {
        CGPoint(
            x: lhs.x + cos(rhs.angle) * rhs.length,
            // y increases downwards, so make this minus
            // so angles are interpreted in the usual cartesian sense
            y: lhs.y - sin(rhs.angle) * rhs.length
        )
    }
    static func += (lhs: inout CGPoint, rhs: Vec) {
        lhs = lhs + rhs
    }
}

//struct Helpers {
//    static func endPoint(from start: CGPoint, angle: CGFloat, length: CGFloat) -> CGPoint {
//        let dx = cos(angle) * length
//        let dy = sin(angle) * length
//        return CGPoint(x: start.x + dx, y: start.y + dy)
//    }
//}

extension CGPoint {
    static func + (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
        return CGPoint(x: lhs.x + rhs.x,
                       y: lhs.y + rhs.y)
    }
    
    static func += (lhs: inout CGPoint, rhs: CGPoint) {
        lhs = lhs + rhs
    }
}

enum MathError: Error {
    case RangeError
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
    func withAngle(_ newAngle: CGFloat) -> BoundedBoxInput {
        return BoundedBoxInput(in: box, from: pos, at: newAngle)
    }
    
    public func draw(_ ctx: GraphicsContext) {
        let r = 5.0
        ctx.stroke(Path(box), with: .color(.green), lineWidth: 1)
        ctx.fill(Path(
            ellipseIn:
                CGRect(
                    origin: CGPoint(x:pos.x - r/2, y: pos.y - r/2),
                    size: CGSize(width:r, height: r))),
            with: .color(.red));
    }
}

struct BoundedBoxSolver {
    var box: CGRect
    var pos: CGPoint
    
    init (from pos: CGPoint, to box: CGRect) {
        self.box = box
        self.pos = pos
    }
    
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

struct Thrower {
    let strength: Float // v_0
    let boundary: CGRect
    init(strength: Float, boundedBy boundary: CGRect) {
        self.boundary = boundary
        self.strength = strength
    }
    
    // old code to throw it at a random angle
    private func throwAtAngle(dist: GKRandomDistribution) -> Float {
        let rad: Float = dist.nextUniform() * Float.pi / 2.0;
        let vx: Float = cos(rad) * strength
        let vy: Float = sin(rad) * strength
        let g: Float = 9.8
        
        let t_f = (vy + sqrtf(vy*vy + 2 * g)) / g
        
        // now we've picked a distance from point
        let r = vx * t_f;
        return r;
    }
    
    
    // TODO i have decided to use SI units for everything, thus g=9.8m/s^2
    public func throwObject(from pos: CGPoint) -> CGPoint {
        // throws it in any direction
        let dist = GKRandomDistribution(lowestValue: 1, highestValue: 100)
        let theta: CGFloat = CGFloat(dist.nextUniform() * Float.pi * 2.0);
        
        let problem = BoundedBoxInput(in: boundary, from: pos, at: theta)
        let solution = BoundedBoxSolver.solve(for: problem)
        let distToEdge = solution.distance
        
        
        
        let rDist = GKGaussianDistribution(
            randomSource: GKRandomSource() ,
            mean: Float(distToEdge / 2),
            deviation: 0.2)
        
        let r = CGFloat(rDist.nextUniform()) * distToEdge
        
        let vec = CGPoint(x: Int(r * cos(theta)), y: Int(r * sin(theta)))
        
        let resultPoint = pos + vec;
        print("goblin threw for a distance of " + String(describing: r) + " at an angle of " + String(describing: theta))
        
        return resultPoint;
    }
}

struct Polygon {
    let vertices : [CGPoint]
    init (vertices: [CGPoint]) {
        self.vertices = vertices
    }
    
    public static func random(count: Int) -> Polygon {
        // start all relative to 00, they can be offset later
        var curPos = CGPoint(x: 0, y: 0)
        // TODO these should be scaled to the environment (lower highestValue = lower strength)
        let strength :Float = 20.0
        let rectangle = CGRect(x: 0, y: 0, width: 100, height: 100)
        let goblin = Thrower(strength: strength, boundedBy: rectangle)
        
        var vertices: [CGPoint] = []
        for _ in 1...count {
            curPos = goblin.throwObject(from: curPos)
            
            // let the first vertex be random so we dont always start at V_0
            vertices.append(curPos)
        }
        
        return Polygon(vertices: vertices)
    }
}
