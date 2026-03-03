import SwiftUI
import Combine
import CoreAudio

final class AudioViewModel: ObservableObject {

    // MARK: - Dependencies

    private let repository: DeviceRepository
    private let hardwareService: AudioHardwareService
    private let levelProvider: AudioLevelProvider

    // MARK: - Published State

    /// 전체 디바이스 목록 (Repository Source of Truth)
    @Published private(set) var devices: [AudioDevice] = []

    /// 에러 메시지 (UI Alert 바인딩용)
    @Published var errorMessage: String?

    @Published var selectedInputID: AudioDeviceID? {
        didSet {
            guard oldValue != selectedInputID,
                  let id = selectedInputID else { return }

            do {
                try hardwareService.setDefaultInputDevice(id)
            } catch {
                errorMessage = "입력 디바이스 변경 실패: \(error.localizedDescription)"
                selectedInputID = oldValue   // 🔥 롤백 (중요)
            }
        }
    }

    @Published var selectedOutputID: AudioDeviceID? {
        didSet {
            guard oldValue != selectedOutputID,
                  let id = selectedOutputID else { return }

            do {
                try hardwareService.setDefaultOutputDevice(id)
            } catch {
                errorMessage = "출력 디바이스 변경 실패: \(error.localizedDescription)"
                selectedOutputID = oldValue  // 🔥 롤백
            }
        }
    }

    /// 실시간 입력 레벨
    @Published var inputLevel: Float = 0

    // MARK: - Derived State (UI 전용)

    var inputDevices: [AudioDevice] {
        devices.filter { $0.hasInput }
    }

    var outputDevices: [AudioDevice] {
        devices.filter { $0.hasOutput }
    }

    // MARK: - Init

    init(
        repository: DeviceRepository = CoreAudioDeviceRepository(),
        hardwareService: AudioHardwareService = CoreAudioHardwareService(),
        levelProvider: AudioLevelProvider = AVAudioEngineLevelProvider()
    ) {
        self.repository = repository
        self.hardwareService = hardwareService
        self.levelProvider = levelProvider

        bind()
        loadDevices()
    }

    // MARK: - Public API

    func loadDevices() {

        let newDevices = repository.fetchAll()
        devices = newDevices

        if let currentInput = selectedInputID,
           !inputDevices.contains(where: { $0.id == currentInput }) {
            selectedInputID = inputDevices.first?.id
        }

        if let currentOutput = selectedOutputID,
           !outputDevices.contains(where: { $0.id == currentOutput }) {
            selectedOutputID = outputDevices.first?.id
        }

        if selectedInputID == nil {
            selectedInputID = inputDevices.first?.id
        }

        if selectedOutputID == nil {
            selectedOutputID = outputDevices.first?.id
        }
    }

    // MARK: - Private

    private func bind() {

        levelProvider.levelHandler = { [weak self] level in
            DispatchQueue.main.async {
                self?.inputLevel = level
            }
        }

        hardwareService.startMonitoring { [weak self] in
            DispatchQueue.main.async {
                self?.loadDevices()
            }
        }
    }

    deinit {
        hardwareService.stopMonitoring()
    }
}
