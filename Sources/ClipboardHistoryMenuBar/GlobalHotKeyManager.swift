import Carbon.HIToolbox
import Foundation

final class GlobalHotKeyManager {
    var onHotKey: (() -> Void)?

    private var hotKeyReference: EventHotKeyRef?
    private var eventHandlerReference: EventHandlerRef?
    private let hotKeyID = EventHotKeyID(
        signature: 0x43484D42,
        id: 1
    )

    init() {
        installEventHandlerIfNeeded()
    }

    deinit {
        unregisterShortcut()
        if let eventHandlerReference {
            RemoveEventHandler(eventHandlerReference)
        }
    }

    func registerShortcut(_ shortcut: KeyboardShortcut?) {
        unregisterShortcut()

        guard let shortcut else { return }

        RegisterEventHotKey(
            shortcut.keyCode,
            shortcut.modifiers,
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &hotKeyReference
        )
    }

    private func unregisterShortcut() {
        if let hotKeyReference {
            UnregisterEventHotKey(hotKeyReference)
            self.hotKeyReference = nil
        }
    }

    private func installEventHandlerIfNeeded() {
        guard eventHandlerReference == nil else { return }

        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, userData in
                guard let event, let userData else { return noErr }

                let manager = Unmanaged<GlobalHotKeyManager>
                    .fromOpaque(userData)
                    .takeUnretainedValue()

                var eventHotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &eventHotKeyID
                )

                if status == noErr && eventHotKeyID.id == manager.hotKeyID.id {
                    let callbackAddress = Int(bitPattern: userData)
                    DispatchQueue.main.async {
                        guard let callbackUserData = UnsafeMutableRawPointer(bitPattern: callbackAddress) else {
                            return
                        }
                        let manager = Unmanaged<GlobalHotKeyManager>
                            .fromOpaque(callbackUserData)
                            .takeUnretainedValue()
                        manager.onHotKey?()
                    }
                }

                return noErr
            },
            1,
            &eventSpec,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerReference
        )
    }
}
