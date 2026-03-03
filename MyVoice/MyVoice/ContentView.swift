// ContentView.swift
import SwiftUI

struct ContentView: View {

    @StateObject private var viewModel = AudioViewModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {

            Text("MyVoice v1")
                .font(.title)

            // 🎤 입력 장치 선택
            VStack(alignment: .leading) {
                Text("Input Device")
                    .font(.headline)

                Picker("Input Device", selection: $viewModel.selectedInputID) {
                    ForEach(viewModel.inputDevices) { device in
                        Text(device.name)
                            .tag(Optional(device.id))
                    }
                }
                .pickerStyle(.menu)
            }

            // 🎧 출력 장치 선택
            VStack(alignment: .leading) {
                Text("Output Device")
                    .font(.headline)

                Picker("Output Device", selection: $viewModel.selectedOutputID) {
                    ForEach(viewModel.outputDevices) { device in
                        Text(device.name)
                            .tag(Optional(device.id))
                    }
                }
                .pickerStyle(.menu)
            }

            Spacer()
        }
        .padding()
        .frame(width: 500, height: 300)
        .onAppear {
            viewModel.loadDevices()
        }
    }
}
