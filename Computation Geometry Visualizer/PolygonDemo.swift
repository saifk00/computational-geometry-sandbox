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
    @State private var vertexCountF: Float = 3.0
    @State private var solution: RandomPolygonSolution = RandomPolygonSolver
        .solve(for: RandomPolygonInput(
            boundingBox: CGRect(origin: .zero, size: CGSize(width: 400, height: 400)),
            vertexCount: 3))
    
    var body: some View {
        VStack {
            Text("Polygon Demo (N= \(Int(vertexCountF)))")
            Slider(value: $vertexCountF, in: 3...50)
            Button("New Polygon") {
                // fill canvas
                // TODO someone else should generate box
                let size = CGSize(width: width, height: height)
                let box = CGRect(origin: .zero, size:  size)
                // TODO slider for vertexCount
                let vertexCount = Int(vertexCountF)
                let polyInput = RandomPolygonInput(boundingBox: box, vertexCount: vertexCount)
                
                solution = RandomPolygonSolver.solve(for: polyInput)
            }
            Canvas {
                ctx,
                size in

                solution.draw(ctx)
                solution.problem.boundingBox.draw(ctx)
            }.frame(width: width, height: height)
        }.padding()
    }
}

#Preview {
    PolygonDemo()
}
