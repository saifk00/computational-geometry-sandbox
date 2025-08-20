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
    
    public func draw(_ ctx: GraphicsContext, color: Color = .blue) {
        var solutionLine = Path()
        solutionLine.move(to: vertices[0])
        for target in vertices[1...] {
            solutionLine.addLine(to: target)
        }
        // close the loop
        solutionLine.addLine(to: vertices[0])
        
        ctx.stroke(solutionLine, with: .color(color), lineWidth: 1)
    }
}


// problem: given a bounding box and a vertex count,
// generate a convex {@link Polygon} that is contained within
// the box.
struct RandomPolygonInput {
    var boundingBox: CGRect
    var vertexCount: Int
    
    public func draw(_ ctx: GraphicsContext) {
        boundingBox.draw(ctx)
    }
}

struct RandomPolygonSolution {
    let problem: RandomPolygonInput
    let boundedPolygon: Polygon
    let origin: CGPoint
    let isNegativeR: Bool
    
    public func draw(_ ctx: GraphicsContext) {
        let color = isNegativeR ? Color.blue : Color.red
        boundedPolygon.draw(ctx, color: color)
        
        // also draw lines coming from the origin to each point
        // to demonstrate the angles used
        for v in boundedPolygon.vertices {
            var path = Path()
            path.move(to: origin)
            path.addLine(to: v)
            ctx.stroke (path, with: .color(.orange.opacity(0.3)), lineWidth: 1)
        }
    }
}

struct RandomPolygonSolver {
    // TODO animate the line itself
    static func distToLine(angle theta: CGFloat, uPrev: CGPoint, uPrev2: CGPoint) -> CGFloat {
        let (x1, y1) = (uPrev2.x, uPrev2.y)
        let (x2, y2) = (uPrev.x, uPrev.y)
        
        // y1 = mx1 + b
        // y2 = mx2 + b
        // ->
        //  (y1 - y2) = m(x1-x2)
        let m = (y1 - y2) / (x1 - x2)
        let b = y1 - m * x1
        
        // y3 = mx3 + b
        // y3 = Rsin(theta)
        // x3 = Rcos(theta)
        let sinTheta = sin(theta)
        let cosTheta = cos(theta)
        
        // RsinTheta = mRcosTheta + b
        // R(sinTheta - mcosTheta) = b
        // R = b / (sinTheta - mcosTheta)
        let R = (b / (sinTheta - m * cosTheta))
        
        // TODO handle negative R
        if (R <= 0) {
            print("negative R case")
        }
        return R
    }
    
    static func sampleTheta(from: CGFloat) -> CGFloat {
        // dont spin out more than 90 deg
        let maxTheta = min(CGFloat.pi * 2, from + CGFloat.pi / 2)
        return CGFloat.random(in: from..<maxTheta)
    }
    
    static func sampleR(to max: CGFloat) -> CGFloat {
        return CGFloat.random(in:0..<max)
    }
    
    static func polarToCartesian(r: CGFloat, theta: CGFloat) -> CGPoint {
        return CGPoint(x: r * cos(theta), y: r * sin(theta))
    }
    
    static func midPoint(_ box: CGRect) -> CGPoint {
        return CGPoint(x: (box.minX + box.maxX) / 2,
                       y: (box.minY + box.maxY) / 2)
    }
    
    public static func solve(for problem: RandomPolygonInput) -> RandomPolygonSolution {
        // dont bother with 2-point problems
        assert(problem.vertexCount > 2)
        
        // starting at 0, randomly select theta within
        // remaining range
        // theta_i <~ [theta_{i-1}, 2pi]
        
        // select a random length between 0 and the MAX LENGTH
        // which is given by the distance at angle theta to the line
        // r <~ [0, min(distToLine(v_i-1, v_i-2), BoundedBoxSolver.solve(prob))]
        let origin = midPoint(problem.boundingBox)
        let theta0 = sampleTheta(from: 0)
        var boxProblem = BoundedBoxInput(
            in: problem.boundingBox,
            from: origin,
            at: theta0)
        let distToBox0 = BoundedBoxSolver.solve(for: boxProblem).distance
        
        let r0 = sampleR(to: distToBox0)
        
        var vertices: [CGPoint] = []
        vertices.append(origin + polarToCartesian(r: r0, theta: theta0))
        print (vertices)
        
        let theta1 = sampleTheta(from: theta0)
        let distToBox1 = BoundedBoxSolver.solve(for: boxProblem.withAngle(theta1)).distance
        let r1 = sampleR(to: distToBox1)
        vertices.append(origin + polarToCartesian(r: r1, theta: theta1))
        print (vertices)
        
        var thetaPrev = theta1
        var uPrev = vertices[0]
        var uPrev2 = vertices[1]
        var isNegativeR = true
        
        for _ in 2..<problem.vertexCount {
            // TODO may need to set a minimum distance from prev
            // to prevent points from being too close together
            let thetaNext = sampleTheta(from: thetaPrev)
            boxProblem = boxProblem.withAngle(thetaNext)
            let distToBox = BoundedBoxSolver.solve(for: boxProblem).distance
            let distToLine = distToLine(angle: thetaNext, uPrev: uPrev, uPrev2: uPrev2)
            if (distToLine < 0) {
                isNegativeR = false
            }
            let maxR = min(distToBox, abs(distToLine))
            let rNext = sampleR(to: maxR)
            
            let newVertex = origin + polarToCartesian(r: rNext, theta: thetaNext)
            
            uPrev2 = uPrev
            uPrev = newVertex
            thetaPrev = thetaNext
            
            // TODO encapsulate the append + print + origin thing in a lambda
            vertices.append(newVertex)
            print (vertices)
        }
        
        let resultPoly = Polygon(vertices: vertices)
        
        return RandomPolygonSolution(
            problem: problem,
            boundedPolygon: resultPoly,
            origin: origin,
            isNegativeR: isNegativeR)
    }
}
