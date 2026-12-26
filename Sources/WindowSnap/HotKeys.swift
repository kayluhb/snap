import Carbon.HIToolbox
import SnapCore

/// Registers the global shortcuts. Each hot key's ID is the raw value of its `SnapAction`.
@MainActor
enum HotKeys {
    private static let signature: OSType = 0x534E_4150 // "SNAP"
    private static let modifiers = UInt32(cmdKey | optionKey | shiftKey)
    private static var onAction: ((SnapAction) -> Void)?

    /// Returns the actions whose shortcut could not be registered.
    static func register(onAction: @escaping (SnapAction) -> Void) -> [SnapAction] {
        self.onAction = onAction
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)
        )
        let status = InstallEventHandler(
            GetApplicationEventTarget(), handleHotKey, 1, &eventType, nil, nil
        )
        guard status == noErr else { return SnapAction.allCases }
        return SnapAction.allCases.filter { !register($0) }
    }

    fileprivate static func perform(id: UInt32) {
        guard let action = SnapAction(rawValue: id) else { return }
        onAction?(action)
    }

    private static func register(_ action: SnapAction) -> Bool {
        var reference: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: signature, id: action.rawValue)
        let status = RegisterEventHotKey(
            UInt32(action.keyCode), modifiers, hotKeyID, GetApplicationEventTarget(), 0, &reference
        )
        return status == noErr
    }
}

private func handleHotKey(
    _: EventHandlerCallRef?, event: EventRef?, _: UnsafeMutableRawPointer?
) -> OSStatus {
    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
        nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID
    )
    guard status == noErr else { return status }
    let id = hotKeyID.id
    // Carbon delivers application events on the main thread.
    MainActor.assumeIsolated { HotKeys.perform(id: id) }
    return noErr
}

private extension SnapAction {
    var keyCode: Int {
        switch self {
        case .full: kVK_ANSI_F
        case .left: kVK_LeftArrow
        case .right: kVK_RightArrow
        }
    }
}
