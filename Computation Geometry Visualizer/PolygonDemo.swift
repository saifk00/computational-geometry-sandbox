//
//  PolygonDemo.swift
//  Computation Geometry Visualizer
//
//  Created by Saif Khattak on 2025-08-20.
//

import SwiftUI

struct PolygonDemo: View {
    @State private var width: CGFloat = 400
    @State private var height: CGFloat = 400
    @State private var vertexCount: Float = 3.0
    @State private var solution: RandomPolygonSolution = RandomPolygonSolver
        .solve(for: RandomPolygonInput(
            boundingBox: CGRect(origin: .zero, size: CGSize(width: 400, height: 400)),
            vertexCount: 3))
    @State private var animationStep = 0
    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack {
            Text("Polygon Demo (N= \(vertexCount)))")
            Slider(value: $vertexCount, in: 3...50, step: 1)
            Button("New Polygon") {
                // fill canvas
                // TODO someone else should generate box
                let size = CGSize(width: width, height: height)
                let box = CGRect(origin: .zero, size:  size)
                // TODO slider for vertexCount
                let polyInput = RandomPolygonInput(boundingBox: box, vertexCount: Int(vertexCount))
                
                solution = RandomPolygonSolver.solve(for: polyInput)
                animationStep = 0
            }
            Canvas {
                ctx,
                size in
                solution.draw(ctx, to: animationStep)
            }.frame(width: width, height: height)
                .onReceive(timer) { _ in
                    animationStep = (animationStep + 1) % solution.steps.count;
                }
        }.padding()
    }
}

#Preview {
    PolygonDemo()
}
