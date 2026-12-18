import Carbon.HIToolbox

@MainActor
final class ToggleShortcut {
    private var handler: EventHandlerRef?
    private var hotKey: EventHotKeyRef?
    private let toggle: () -> Void

    init(toggle: @escaping () -> Void) { self.toggle = toggle }

    func start() -> Bool {
        if hotKey != nil { return true }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let result = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let context, let event else { return OSStatus(eventNotHandledErr) }
            var key = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                           EventParamType(typeEventHotKeyID), nil,
                                           MemoryLayout<EventHotKeyID>.size, nil, &key)
            guard status == noErr, key.signature == 0x464F4C42, key.id == 1 else {
                return OSStatus(eventNotHandledErr)
            }
            let shortcut = Unmanaged<ToggleShortcut>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { shortcut.toggle() }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard result == noErr else { return false }
        let key = EventHotKeyID(signature: 0x464F4C42, id: 1)
        guard RegisterEventHotKey(UInt32(kVK_ANSI_Comma), UInt32(optionKey | cmdKey), key,
                                  GetApplicationEventTarget(), 0, &hotKey) == noErr else {
            stop()
            return false
        }
        return true
    }

    func stop() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        hotKey = nil
        handler = nil
    }
}
