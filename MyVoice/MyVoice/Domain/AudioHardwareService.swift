import CoreAudio

//protocol AudioHardwareService {
protocol AudioHardwareService: AnyObject {
    func setDefaultInputDevice(_ id: AudioDeviceID) throws
    func setDefaultOutputDevice(_ id: AudioDeviceID) throws
    /// 디바이스 변경 감지 시작
    func startMonitoring(_ handler: @escaping () -> Void)

    /// 감지 중지
    func stopMonitoring()
}
