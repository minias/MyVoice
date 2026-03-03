import CoreAudio

final class CoreAudioDeviceRepository: DeviceRepository {

    // MARK: - Public

    func fetchAll() -> [AudioDevice] {

        var size: UInt32 = 0

        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        guard AudioObjectGetPropertyDataSize(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size
        ) == noErr else {
            return []
        }

        let count = Int(size) / MemoryLayout<AudioDeviceID>.size
        var ids = [AudioDeviceID](repeating: 0, count: count)

        guard AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &ids
        ) == noErr else {
            return []
        }

        return ids.map { id in
            AudioDevice(
                id: id,
                name: deviceName(id),
                hasInput: hasInput(id),
                hasOutput: hasOutput(id)
            )
        }
    }

    // MARK: - Device Name (안전한 CFString 브릿징)

    private func deviceName(_ id: AudioDeviceID) -> String {

        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceNameCFString,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var size = UInt32(MemoryLayout<CFString?>.size)
        var name: CFString?

        let status = withUnsafeMutablePointer(to: &name) {
            AudioObjectGetPropertyData(
                id,
                &address,
                0,
                nil,
                &size,
                $0
            )
        }

        guard status == noErr else {
            return "Unknown"
        }

        return name as String? ?? "Unknown"
    }

    // MARK: - Input / Output Check

    private func hasInput(_ id: AudioDeviceID) -> Bool {
        channelCount(id, scope: kAudioDevicePropertyScopeInput) > 0
    }

    private func hasOutput(_ id: AudioDeviceID) -> Bool {
        channelCount(id, scope: kAudioDevicePropertyScopeOutput) > 0
    }

    // MARK: - Channel Count (메모리 안전 버전)

    private func channelCount(
        _ id: AudioDeviceID,
        scope: AudioObjectPropertyScope
    ) -> Int {

        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )

        var size: UInt32 = 0

        guard AudioObjectGetPropertyDataSize(
            id,
            &address,
            0,
            nil,
            &size
        ) == noErr else {
            return 0
        }

        let buffer = UnsafeMutableRawPointer.allocate(
            byteCount: Int(size),
            alignment: MemoryLayout<AudioBufferList>.alignment
        )

        defer { buffer.deallocate() }

        guard AudioObjectGetPropertyData(
            id,
            &address,
            0,
            nil,
            &size,
            buffer
        ) == noErr else {
            return 0
        }

        let audioBufferList = buffer.bindMemory(
            to: AudioBufferList.self,
            capacity: 1
        )

        let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)

        return buffers.reduce(0) { $0 + Int($1.mNumberChannels) }
    }
}
