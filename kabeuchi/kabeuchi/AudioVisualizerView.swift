//
//  AudioVisualizerView.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import SwiftUI

struct AudioVisualizerView: View {
    let isRecording: Bool
    @State private var animationPhase = 0.0

    private let barCount = 40
    private let maxHeight: CGFloat = 60

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<barCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.blue)
                    .frame(
                        width: 4,
                        height: barHeight(for: index)
                    )
                    .animation(
                        isRecording ?
                        .easeInOut(duration: 0.5)
                        .repeatForever(autoreverses: true)
                        .delay(Double(index) * 0.02) :
                        .none,
                        value: animationPhase
                    )
            }
        }
        .onAppear {
            if isRecording {
                animationPhase = 1.0
            }
        }
        .onChange(of: isRecording) { _, newValue in
            animationPhase = newValue ? 1.0 : 0.0
        }
    }

    private func barHeight(for index: Int) -> CGFloat {
        let normalizedIndex = Double(index) / Double(barCount - 1)
        let baseHeight: CGFloat = 10

        if isRecording {
            let wave1 = sin(normalizedIndex * .pi * 2 + animationPhase * .pi * 2) * 0.5 + 0.5
            let wave2 = sin(normalizedIndex * .pi * 4 + animationPhase * .pi * 3) * 0.3 + 0.3
            return baseHeight + (wave1 + wave2) * (maxHeight - baseHeight)
        } else {
            return baseHeight
        }
    }
}