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
    
    static func * (lhs: CGPoint, rhs: CGPoint) -> CGFloat {
        return lhs.x * lhs.x + rhs.x * rhs.x
    }
}


extension CGPoint {
    static func + (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
        return CGPoint(x: lhs.x + rhs.x,
                       y: lhs.y + rhs.y)
    }
    
    static func - (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
        return CGPoint(x: lhs.x - rhs.x,
                       y: lhs.y - rhs.y)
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
    let steps: [RandomPolygonSolverStep]
    
    public func draw(_ ctx: GraphicsContext, to step: Int) {
        problem.draw(ctx)
        
        let color = isNegativeR ? Color.blue : Color.red
        boundedPolygon.draw(ctx, color: color)
        
        steps[step].draw(ctx, origin: origin)
        
        ctx.draw(Text("""
            origin: [\(origin.x), \(origin.y)]
            """),
                 in: CGRect(
                    // arbitrary padding
                    origin: CGPoint(x: 7, y: 5),
                    size: CGSize(width: problem.boundingBox.width, height: 20)))
    }
}

protocol RandomPolygonSolverStep {
    var vertex: CGPoint { get }
    
    // TODO: we shouldnt have to pass in origin here;
    // what if theres other stuff to pass?
    func draw(_ ctx: GraphicsContext, origin: CGPoint)
}

// TODO: make this better
struct DrawUtils {
    static func makePath(from: CGPoint, to: CGPoint) -> Path {
        var path = Path()
        path.move(to: from)
        path.addLine(to: to)
        return path
    }
}

struct FirstStep : RandomPolygonSolverStep {
    let vertex: CGPoint
    let distToBox: BoundedBoxSolution
    
    func draw(_ ctx: GraphicsContext, origin: CGPoint){
        ctx.stroke (DrawUtils.makePath(from: origin, to:vertex), with: .color(.orange.opacity(0.3)), lineWidth: 1)
        let r = ((vertex - origin) * (vertex - origin)).squareRoot()
        distToBox.draw(ctx, color: .orange.opacity(0.3))
        ctx.draw(Text("""
                distToBox: \(distToBox.distance)
                R: \(r)
            """),
                 in: CGRect(origin:origin, size: CGSize(width: distToBox.distance, height: 50)))
    }
}

struct SecondStep : RandomPolygonSolverStep {
    let vertex: CGPoint
    let prevTheta: CGFloat
    let distToBox: BoundedBoxSolution
    
    func draw(_ ctx: GraphicsContext, origin: CGPoint){
        ctx.stroke (DrawUtils.makePath(from: origin, to:vertex), with: .color(.orange.opacity(0.3)), lineWidth: 1)
        
        // TODO draw an arc going from prevTheta to curTheta
        // at the radius of the current vertex
        let r = ((vertex - origin) * (vertex - origin)).squareRoot()
        
        distToBox.draw(ctx, color: .orange.opacity(0.3))
        ctx.draw(Text("""
                distToBox: \(distToBox.distance)
                R: \(r)
            """),
                 in: CGRect(origin:origin, size: CGSize(width: distToBox.distance, height: 50)))
    }
}


struct IterativeStep : RandomPolygonSolverStep {
    let vertex: CGPoint
    let prevTheta: CGFloat
    let distToBox: BoundedBoxSolution
    let distToLine: DistToLineSolution
    
    func draw(_ ctx: GraphicsContext, origin: CGPoint){
        ctx.stroke (DrawUtils.makePath(from: origin, to:vertex), with: .color(.orange.opacity(0.3)), lineWidth: 1)
        
        distToBox.draw(ctx, color: .red.opacity(0.3))
        let box = distToBox.problem.box
        distToLine.draw(ctx, boundedBy: box)
        let r = ((vertex - origin) * (vertex - origin)).squareRoot()
        
        ctx.draw(Text("""
                distToBox: \(distToBox.distance)
                distToLine: \(distToLine.distance)
                R: \(r)
            """),
                 in: CGRect(origin:origin, size: CGSize(width: distToBox.distance, height: 50)))
    }
}

class MyGaussianDistribution {
    private let randomSource: GKRandomSource
    let mean: CGFloat
    let deviation: CGFloat

    init(randomSource: GKRandomSource, mean: CGFloat, deviation: CGFloat) {
        precondition(deviation >= 0)
        self.randomSource = randomSource
        self.mean = mean
        self.deviation = deviation
    }

    func nextFloat() -> CGFloat {
        guard deviation > 0 else { return mean }

        let x1 = CGFloat(randomSource.nextUniform()) // a random number between 0 and 1
        let x2 = CGFloat(randomSource.nextUniform()) // a random number between 0 and 1
        let z1 = sqrt(-2 * log(x1)) * cos(2 * .pi * x2) // z1 is normally distributed

        // Convert z1 from the Standard Normal Distribution to our Normal Distribution
        return CGFloat(z1 * deviation + mean)
    }
}

struct RandomPolygonSolver {
    static func sampleR(to max: CGFloat) -> CGFloat {
        // minimum distance to avoid fp issues
        // TODO: should be a fraction of bounding box size
        let dist = MyGaussianDistribution(
            randomSource: GKRandomSource(),
            mean: max / 4.0,
            // TODO: let the user slide this value
            // think about how to make the plumbing more efficient -
            // should be easy to quickly add a slider to a deep internal variable
            deviation: max / 8.0)
        // mult by max to get it in the range [0, max]
        return dist.nextFloat()
    }
    
    static func polarToCartesian(r: CGFloat, theta: CGFloat) -> CGPoint {
        // negative y factor since we want theta=0 ->
        return CGPoint(x: r * cos(theta), y: -r * sin(theta))
    }
    
    static func midPoint(_ box: CGRect) -> CGPoint {
        return CGPoint(x: (box.minX + box.maxX) / 2,
                       y: (box.minY + box.maxY) / 2)
    }
    
    
    // sample them all at once as indep. variables instead of in sequence
    // this allows us to make sure theyre a reasonable distance apart
    static func sampleThetas(n: Int) -> [CGFloat] {
        var thetas  : [CGFloat] = [0.0]
        let dist = MyGaussianDistribution(
            randomSource: GKRandomSource(),
            mean: 2.0 * .pi / CGFloat(n),
            deviation: .pi / 8)
        
        // TODO: as we get closer to 2pi, we should scale the distribution
        //      so that we dont end up trying to place a whole bunch of points
        //      in a small space
        for i in 1..<n {
            let thetaPrev = thetas[i-1]
            // mult by 2pi to get it in the range [0, 4pi/N]
            let theta = thetaPrev + dist.nextFloat()
            let thetaClipped = max(min(theta, 2 * .pi), 0)
            thetas.append(thetaClipped)
        }
        
        return thetas
    }
 
    public static func solve(for problem: RandomPolygonInput) -> RandomPolygonSolution {
        // dont bother with 2-point problems
        assert(problem.vertexCount > 2)
        
        var steps :[RandomPolygonSolverStep] = []
        let thetas = sampleThetas(n: problem.vertexCount)

        let origin = midPoint(problem.boundingBox)
        let theta0 = thetas[0]
        var boxProblem = BoundedBoxInput(
            in: problem.boundingBox,
            from: origin,
            at: theta0)
        let boxSolution0 = BoundedBoxSolver.solve(for: boxProblem)
        let distToBox0 = boxSolution0.distance
        
        let r0 = sampleR(to: distToBox0)
        
        var vertices: [CGPoint] = []
        let v0 = origin + polarToCartesian(r: r0, theta: theta0)
        vertices.append(v0)
        steps.append(FirstStep(vertex: v0, distToBox: boxSolution0))
        
        let theta1 = thetas[1]
        let boxSolution1 = BoundedBoxSolver.solve(for: boxProblem.withAngle(theta1))
        let distToBox1 = boxSolution1.distance
        let r1 = sampleR(to: distToBox1)
        let v1 = origin + polarToCartesian(r: r1, theta: theta1)
        vertices.append(v1)
        steps.append(SecondStep(vertex: v1, prevTheta: theta0, distToBox: boxSolution1))
        
        var thetaPrev = theta1
        var uPrev2 = vertices[0]
        var uPrev = vertices[1]
        var isNegativeR = true
        
        for i in 2..<problem.vertexCount {
            // TODO may need to set a minimum distance from prev
            // to prevent points from being too close together
            let thetaNext = thetas[i]
            boxProblem = boxProblem.withAngle(thetaNext)
            let boxSolution = BoundedBoxSolver.solve(for: boxProblem)
            let distToBox = boxSolution.distance
            
            let lineProblem = DistToLineInput(p1: uPrev, p2: uPrev2, angle: thetaNext, origin:origin)
            let distToLineSolution = DistToLineSolver.solve(for: lineProblem)
            let distToLine = distToLineSolution.distance
            if (distToLine < 0) {
                isNegativeR = false
            }
            // negative distToLine means its unreachable, so only the box distance matters
            // the box distance is always nonnegative
            let maxR = distToLine >= 0 ? min(distToBox, distToLine) : distToBox
            let rNext = sampleR(to: maxR)
            
            let newVertex = origin + polarToCartesian(r: rNext, theta: thetaNext)
            
            // TODO only some steps have a distToLine property
            // (the first two dont). How can we make the schema different
            // without specializing the rendering behaviour?
            steps.append(IterativeStep(
                vertex: newVertex,
                prevTheta: thetaPrev,
                distToBox: boxSolution,
                distToLine: distToLineSolution))
            
            uPrev2 = uPrev
            uPrev = newVertex
            thetaPrev = thetaNext
            
            // TODO encapsulate the append + print + origin thing in a lambda
            vertices.append(newVertex)
        }
        
        let resultPoly = Polygon(vertices: vertices)
        
        return RandomPolygonSolution(
            problem: problem,
            boundedPolygon: resultPoly,
            origin: origin,
            isNegativeR: isNegativeR,
            steps: steps)
    }
}
