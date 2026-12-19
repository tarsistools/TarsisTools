import Foundation
import AppKit
import Carbon

/// Atajo global ⌥⌘M mediante Carbon, sin necesitar permisos de Accesibilidad.
final class HotKeyManager {
    static let shared = HotKeyManager()

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private var onPressed: (() -> Void)?
    private(set) var isRegistered = false

    private init() {}

    func configure(onPressed: @escaping () -> Void) {
        self.onPressed = onPressed
        guard handlerRef == nil else { return }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let userData = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData -> OSStatus in
                guard let userData, let event else { return noErr }
                let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                if status == noErr, hotKeyID.id == 1 {
                    DispatchQueue.main.async {
                        manager.onPressed?()
                    }
                }
                return noErr
            },
            1,
            &eventType,
            userData,
            &handlerRef
        )
    }

    func setEnabled(_ enabled: Bool) {
        if enabled {
            guard hotKeyRef == nil else { isRegistered = true; return }
            var reference: EventHotKeyRef?
            let hotKeyID = EventHotKeyID(signature: OSType(0x41495245), id: 1) // 'AIRE'
            let status = RegisterEventHotKey(
                UInt32(kVK_ANSI_M),
                UInt32(cmdKey | optionKey),
                hotKeyID,
                GetApplicationEventTarget(),
                0,
                &reference
            )
            if status == noErr {
                hotKeyRef = reference
                isRegistered = true
            } else {
                isRegistered = false
            }
        } else {
            if let hotKeyRef {
                UnregisterEventHotKey(hotKeyRef)
            }
            hotKeyRef = nil
            isRegistered = false
        }
    }
}
