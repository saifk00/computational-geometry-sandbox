//
//  Polygon.swift
//  Computation Geometry Visualizer
//
//  Created by Saif Khattak on 2025-08-17.
//
import GameKit
import SwiftUICore

struct Point {
    let x: Int
    let y: Int
    
    static func + (lhs: Point, rhs: Point) -> Point {
        return Point(x: lhs.x + rhs.x, y: lhs.y + rhs.y)
    }
}

enum MathError: Error {
    case RangeError
}

struct BoundedBoxProblem {
    // TODO how to separate the rendering of this problem from its implementation?
    // probably return a struct with all relevant fields and then implement a renderer! can we make that generic?
    public static func getDistance(from pos: CGPoint, to box: CGRect, at angle: CGFloat, ctx: Optional<GraphicsContext>) -> CGFloat {
        // given we are at cgPos, and shooting a ray at angle theta,
        // what is the distance to the bounding box?
        let dX_MAX = box.maxX - pos.x
        let dX_MIN = pos.x - box.minX
        let dY_MAX = box.maxY - pos.y
        let dY_MIN = pos.y - box.minY
        
        
        ctx?.stroke(Path(box), with: .color(.green), lineWidth: 1)
        ctx?.fill(Path(
            ellipseIn:
                CGRect(
                    origin: pos,
                    size: CGSize(width:5, height: 5))),
            with: .color(.red));
        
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
        let u1 = atan2(dX_MAX, dY_MIN)
        let u2 = atan2(dX_MIN, -dY_MIN)
        let u3 = atan2(dX_MAX, -dY_MAX)
        let u4 = atan2(dX_MIN, dY_MAX)
        
        let cosAngle = cos(angle)
        let sinAngle = sin(angle)
        
        switch angle {
        case 0..<u1, u4..<2*CGFloat.pi:
            return dX_MAX / cosAngle
        case u1..<u2:
            return dY_MIN / sinAngle
        case u2..<u3:
            return -dX_MIN / cosAngle
        case u3..<u4:
            return -dY_MAX / sinAngle
        default:
            preconditionFailure("angle out of range")
        }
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
    public func throwObject(from pos: Point) -> Point {
        // throws it in any direction
        let dist = GKRandomDistribution(lowestValue: 1, highestValue: 100)
        let theta: CGFloat = CGFloat(dist.nextUniform() * Float.pi * 2.0);
        
        let cgPos = CGPoint(x: pos.x, y: pos.y)
        
        let distToEdge = Thrower.getDistance(from: cgPos, to: boundary, at: theta)
        
        
        
        let rDist = GKGaussianDistribution(
            randomSource: GKRandomSource() ,
            mean: Float(distToEdge / 2),
            deviation: 0.2)
        
        let r = CGFloat(rDist.nextUniform()) * distToEdge
        
        let vec = Point(x: Int(r * cos(theta)), y: Int(r * sin(theta)))
        
        let resultPoint = pos + vec;
        print("goblin threw for a distance of " + String(describing: r) + " at an angle of " + String(describing: theta))
        
        return resultPoint;
    }
}

struct Polygon {
    let vertices : [Point]
    init (vertices: [Point]) {
        self.vertices = vertices
    }
    
    public static func random(count: Int) -> Polygon {
        // start all relative to 00, they can be offset later
        var curPos = Point(x: 0, y: 0)
        // TODO these should be scaled to the environment (lower highestValue = lower strength)
        let strength :Float = 20.0
        let rectangle = CGRect(x: 0, y: 0, width: 100, height: 100)
        let goblin = Thrower(strength: strength, boundedBy: rectangle)
        
        var vertices: [Point] = []
        for _ in 1...count {
            curPos = goblin.throwObject(from: curPos)
            
            // let the first vertex be random so we dont always start at V_0
            vertices.append(curPos)
        }
        
        return Polygon(vertices: vertices)
    }
}
