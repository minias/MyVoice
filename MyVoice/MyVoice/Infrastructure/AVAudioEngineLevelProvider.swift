import AVFoundation

final class AVAudioEngineLevelProvider: AudioLevelProvider {

    var levelHandler: ((Float) -> Void)?

    private let engine = AVAudioEngine()

    func start(deviceID: AudioDeviceID) {

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        input.installTap(onBus: 0,
                         bufferSize: 1024,
                         format: format) { [weak self] buffer, _ in

            guard let channelData = buffer.floatChannelData else { return }
            let data = channelData.pointee
            let frameLength = Int(buffer.frameLength)

            var sum: Float = 0
            for i in 0..<frameLength {
                sum += abs(data[i])
            }

            let avg = sum / Float(frameLength)

            DispatchQueue.main.async {
                self?.levelHandler?(avg)
            }
        }

        try? engine.start()
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }
}
