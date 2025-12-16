//
//  ContentView.swift
//  BezierCurve
//
//  Created by Baldeep on 16/12/25.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        BezierViewRepresentable()
            .background(Color.white)
    }
}

struct BezierViewRepresentable: UIViewRepresentable {
    func makeUIView(context: Context) -> BezierView {
        let view = BezierView()
        view.backgroundColor = .white
        return view
    }
    
    func updateUIView(_ uiView: BezierView, context: Context) {
        uiView.setNeedsDisplay()
    }
}

#Preview {
    ContentView()
}
