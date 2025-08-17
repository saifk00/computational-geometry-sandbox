//
//  ContentView.swift
//  Computation Geometry Visualizer
//
//  Created by Saif Khattak on 2025-08-17.
//

import SwiftUI
import MetalKit

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("My Damn App")
            MyRendering()
                Canvas {
                    ctx,
                    size in
                    let dist = BoundedBoxProblem.getDistance(
                        from: CGPoint(x: 100, y: 100),
                        to: CGRect(x:50, y:50, width: 50, height: 50),
                        at: CGFloat.pi/3, ctx: ctx)
                    
                }.frame(width: 200, height: 200)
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
