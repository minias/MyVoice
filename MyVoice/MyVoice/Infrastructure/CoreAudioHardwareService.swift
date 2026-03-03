//
//  CoreAudioHardwareService.swift
//

import CoreAudio
import Foundation

final class CoreAudioHardwareService: AudioHardwareService {

    // MARK: - Properties

    private var changeHandler: (() -> Void)?
    private var isMonitoring = false

    // MARK: - CoreAudio Listener (C Callback)

    private static let listener: AudioObjectPropertyListenerProc = {
        (_, _, _, clientData) -> OSStatus in

        guard let clientData else { return noErr }

        let service = Unmanaged<CoreAudioHardwareService>
            .fromOpaque(clientData)
            .takeUnretainedValue()

        service.changeHandler?()

        return noErr
    }

    // MARK: - Monitoring

    func startMonitoring(_ handler: @escaping () -> Void) {

        guard !isMonitoring else { return }

        changeHandler = handler

        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectAddPropertyListener(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            Self.listener,
            UnsafeMutableRawPointer(
                Unmanaged.passUnretained(self).toOpaque()
            )
        )

        if status == noErr {
            isMonitoring = true
        } else {
            print("❌ Failed to start monitoring:", status)
        }
    }

    func stopMonitoring() {

        guard isMonitoring else { return }

        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectRemovePropertyListener(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            Self.listener,
            UnsafeMutableRawPointer(
                Unmanaged.passUnretained(self).toOpaque()
            )
        )

        if status != noErr {
            print("❌ Failed to stop monitoring:", status)
        }

        isMonitoring = false
    }

    // MARK: - Default Device Control

    func setDefaultInputDevice(_ id: AudioDeviceID) throws {
        try set(id, selector: kAudioHardwarePropertyDefaultInputDevice)
    }

    func setDefaultOutputDevice(_ id: AudioDeviceID) throws {
        try set(id, selector: kAudioHardwarePropertyDefaultOutputDevice)
    }

    // MARK: - Private Core Logic

    private func set(
        _ id: AudioDeviceID,
        selector: AudioObjectPropertySelector
    ) throws {

        var deviceID = id

        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let size = UInt32(MemoryLayout<AudioDeviceID>.size)

        let status = AudioObjectSetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            size,
            &deviceID
        )

        guard status == noErr else {
            throw NSError(
                domain: NSOSStatusErrorDomain,
                code: Int(status),
                userInfo: nil
            )
        }
    }
}
