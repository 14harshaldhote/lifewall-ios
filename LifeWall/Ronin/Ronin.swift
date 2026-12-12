import Foundation

/// Ronin mode switch. Turning it on starts a focus session; turning it off ends it.
@MainActor
enum Ronin {
    static func set(_ on: Bool) {
        let store = Store.shared
        store.state.ronin = on
        if on { store.state.startFocus() } else { store.state.endFocus() }
    }
}
