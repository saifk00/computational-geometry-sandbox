//
//  ContentView.swift
//  Computation Geometry Visualizer
//
//  Created by Saif Khattak on 2025-08-17.
//

import SwiftUI
import MetalKit

struct ContentView: View {
    @State private var aspectRatio = 1.0
    @State private var angle = Float.pi / 4.0
    @State private var offset = CGPoint(x: 25, y: 25)
    
    private let timer = Timer.publish(every: 1.0/60.0, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack {
            Text("Bounded Box Toy")
            Slider(value:$aspectRatio, in: 0...1)
            // TODO make aspect ratio better
            let height = 200
            let width = Int(Double(height) * aspectRatio)
            
            Slider(value:$angle, in: 0...Float.pi*2)
            Button("Randomize Point") {
                // pick arandom point inside the current box
                let x = CGFloat.random(in: 0...CGFloat(width))
                let y = CGFloat.random(in: 0...CGFloat(height))
                offset = CGPoint(x: x, y: y)
            }
            .buttonStyle(.borderedProminent)
            

            let box = CGRect(x:50, y:50, width: width, height: height)
            let pos = CGPoint(x: min(box.minX + offset.x, box.maxX),
                              y: min(box.minY + offset.y, box.maxY))
            
            let problemAngle = CGFloat(angle)
            let problem = BoundedBoxInput(in: box, from: pos, at: problemAngle)
            
            let solution = BoundedBoxSolver.solve(for: problem)
            let dist = solution.distance
            
            // MyRendering()
            Text("angle: \(problemAngle * 180 / CGFloat.pi)°")
            Text("dist: \(Int(dist))")
            Canvas {
                ctx,
                size in
                solution.draw(ctx)
                let u1 = solution.diangles.0
                let u2 = solution.diangles.1
                let u3 = solution.diangles.2
                let u4 = solution.diangles.3
                
                // use the problem to draw the arcs for the solution
                // itself!
                let s1 = BoundedBoxSolver.solve(for: problem.withAngle(u1))
                s1.draw(ctx, color: Color.orange)
                
                let s2 = BoundedBoxSolver.solve(for: problem.withAngle(u2))
                s2.draw(ctx, color: Color.orange)
                
                let s3 = BoundedBoxSolver.solve(for: problem.withAngle(u3))
                s3.draw(ctx, color: Color.orange)
                
                let s4 = BoundedBoxSolver.solve(for: problem.withAngle(u4))
                s4.draw(ctx, color: Color.orange)
                
                // draw the problem last so the
                // box and point are always visible
                problem.draw(ctx)
            }.frame(width: 300, height: 300)
                .onReceive(timer) { _ in
                    // TODO angle implements 'steppable' then we just
                    // angle.step() it here; then we can make a fancy ease-in
                    angle += (Float.pi / 360)
                    if angle > Float.pi * 2 {
                        angle = 0
                    }
                }
            
        }
        .padding()
    }

}

struct PolygonRenderer {
    
    static func render(poly: Polygon, offset: CGPoint, ctx: GraphicsContext) {
        let vertices = poly.vertices.map { CGPoint(x: $0.x, y: $0.y) }
        var path = Path()
        
        let x0 = CGPoint(x:offset.x + vertices[0].x, y:offset.y + vertices[0].y)
        path.move(to: x0)
        print("started at: \(x0)")
        for vertex in vertices[1...] {
            print(vertex)
            path.addLine(to: vertex)
        }
        
        // close the loop
        path.addLine(to: x0)
        
        ctx.stroke(path, with: .color(.blue), lineWidth: 1)
    }
}

struct MyRendering: View {
    let transform = CGAffineTransform.identity
        .scaledBy(x: 0.5, y: 0.5)
        .translatedBy(x: 150, y: 150)
    var body: some View {
        Canvas {
            ctx,
            size in
            let poly = Polygon.random(count: 5)

            PolygonRenderer.render(poly: poly, offset: CGPoint(x:100, y:100), ctx: ctx)
            ctx.stroke(
                Path(
                    ellipseIn:
                        CGRect(
                            origin: .zero,
                            size:  size)
                ).applying(transform),
                with: .color(.red),
                lineWidth: 5
            )
        }.frame(width: 200, height: 200)
    }
}

#Preview
{
    ContentView()
}
