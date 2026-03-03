import CoreAudio

protocol AudioLevelProvider: AnyObject {
    var levelHandler: ((Float) -> Void)? { get set }
    func start(deviceID: AudioDeviceID)
    func stop()
}
