//
//  ContentView.swift
//  SecretsDemo
//
//  Created by Vasyl Fuchenko on 21.12.2026.
//  Copyright © 2026 Elevion Soft. All rights reserved.
//

import SwiftUI

struct ContentView: View {
    @State private var isKeyVisible = false

    var body: some View {
        VStack(spacing: 24) {
            Text("API Key")
                .font(.title2.bold())

            Text(isKeyVisible ? Secrets.apiKey : String(repeating: "•", count: 16))
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .multilineTextAlignment(.center)
                .padding()
                .frame(maxWidth: .infinity)
                .background(.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                .animation(.default, value: isKeyVisible)

            Button {
                isKeyVisible.toggle()
            } label: {
                Label(isKeyVisible ? "Hide" : "Show",
                      systemImage: isKeyVisible ? "eye.slash" : "eye")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(24)
    }
}

#Preview {
    ContentView()
}
