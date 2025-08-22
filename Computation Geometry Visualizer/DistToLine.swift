//
//  DistToLine.swift
//  Computation Geometry Visualizer
//
//  Created by Saif Khattak on 2025-08-21.
//
import GameKit
import SwiftUICore

struct DistToLineInput {
    let p1 : CGPoint
    let p2 : CGPoint
    let angle: CGFloat
    let origin: CGPoint
}
struct DistToLineSolution {
    let problem: DistToLineInput
    let distance: CGFloat
    let slope: CGFloat
    let yIntercept: CGFloat
    
    func draw(_ ctx: GraphicsContext, boundedBy rect: CGRect) {
        var path = Path()
        
        // eval the line at the 4 possible intersection points
        let p1 = CGPoint(x: rect.minX, y: slope * rect.minX + yIntercept)
        let p2 = CGPoint(x: rect.maxX, y: slope * rect.maxX + yIntercept)
        let p3 = CGPoint(x: (rect.minY - yIntercept) / slope, y: rect.minY)
        let p4 = CGPoint(x: (rect.maxY - yIntercept) / slope, y: rect.maxY)
        
        let pts = [p1, p2, p3, p4].sorted(by: {$0.x < $1.x})
        path.move(to:pts[0])
        for pt in pts[1...] {
            path.addLine(to: pt)
        }
        

        ctx.stroke(path, with: .color(.purple.opacity(0.3)))
    }
}

struct DistToLineSolver {
    static func solve(for problem: DistToLineInput) -> DistToLineSolution {
        let (x1, y1) = (problem.p1.x, problem.p1.y)
        let (x2, y2) = (problem.p2.x, problem.p2.y)
        
        // y1 = mx1 + b
        // y2 = mx2 + b
        // ->
        //  (y1 - y2) = m(x1-x2)
        let m = (y1 - y2) / (x1 - x2)
        let b = y1 - m * x1
        
        // y3 = mx3 + b
        // y3 = origin.y - Rsin(theta)
        // x3 = origin.x + Rcos(theta)
        let theta = problem.angle
        let sinTheta = sin(theta)
        let cosTheta = cos(theta)
        
        let originY = problem.origin.y
        let originX = problem.origin.x
        
        // y0 - Rs = m(x0 + Rc) + b
        // - Rs - mRc = -y0 + mx0 + b
        // -R ( s + mc ) = -y0 + mx0 + b
        // R = (y0 - mx0 - b) / (s + mc)
        let num = originY - m*originX - b
        let R = num / (sinTheta + m * cosTheta)
        
        // if the line is unreachable at the given angle,
        // we will get a negative R. its up to the caller to interpret that
        if (R <= 0) {
            print("negative R case")
        }
        return DistToLineSolution(problem: problem, distance: R, slope: m, yIntercept: b)
    }
}
