import SwiftUI
import UIKit

struct RootView: View {
    @ObservedObject private var store = Store.shared
    @State private var preview: UIImage?
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Ronin") {
                    Toggle("Ronin mode", isOn: Binding(
                        get: { store.state.ronin },
                        set: { on in
                            Ronin.set(on)
                            Task { _ = await Engine.refresh() }
                        }))
                    Button("Open Ronin") {
                        Ronin.set(true)
                        store.route = .ronin
                    }
                }

                Section("Setup") {
                    Button("Grant permissions") { Task { await Permissions.requestAll() } }
                    Button("Set Home = here") { Task { await pin(.home) } }
                    Button("Pin base here (hotel / parking)") { Task { await pin(.base) } }
                    if let base = store.state.base { LabeledContent("Base", value: base.name) }
                    if let home = store.state.home { LabeledContent("Home", value: home.name) }
                }

                Section("Rhythm") {
                    timeRow("Wake (match your alarm)", $store.settings.wakeMin)
                    timeRow("Study from", $store.settings.studyMin)
                    timeRow("Sleep", $store.settings.sleepMin)
                    Stepper("Step goal \(store.settings.stepGoal)", value: $store.settings.stepGoal,
                            in: 2000...20000, step: 500)
                }

                Section("Text on the wallpaper") {
                    TextField("If found", text: $store.settings.ifFound)
                    TextField("Workout", text: $store.settings.workout, axis: .vertical)
                    TextField("Packing list (one per line)", text: $store.settings.packing, axis: .vertical)
                    TextField("Countdown title", text: $store.settings.countdownTitle)
                    DatePicker("Countdown date", selection: Binding(
                        get: { store.settings.countdownDate ?? .now },
                        set: { store.settings.countdownDate = $0 }), displayedComponents: .date)
                }

                Section("Try it") {
                    Button(busy ? "Drawing…" : "Preview wallpaper") { Task { await makePreview() } }
                        .disabled(busy)
                    if let preview {
                        Image(uiImage: preview)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 440)
                            .frame(maxWidth: .infinity)
                    }
                    Button("Desk mode (fake always-on)") { store.route = .desk }
                    Button("3D Homing") { store.route = .homing }
                }
            }
            .navigationTitle("LifeWall")
        }
        .fullScreenCover(item: $store.route) { route in
            switch route {
            case .desk: DeskView()
            case .homing: HomingView()
            case .ronin: RoninScreen()
            }
        }
        .task {
            if let location = await Locator.shared.once() {
                store.state.last = Pin(lat: location.coordinate.latitude, lon: location.coordinate.longitude,
                                       name: "Here", tz: TimeZone.current.identifier)
            }
        }
    }

    private func pin(_ kind: PinKind) async {
        guard let location = await Locator.shared.once() else { return }
        await Pins.save(kind, lat: location.coordinate.latitude, lon: location.coordinate.longitude, name: nil)
    }

    private func makePreview() async {
        busy = true
        let snapshot = await Engine.refresh()
        preview = Renderer.png(snapshot).flatMap { UIImage(data: $0) }
        busy = false
    }

    private func timeRow(_ title: String, _ minutes: Binding<Int>) -> some View {
        DatePicker(title, selection: Binding(
            get: { Calendar.current.startOfDay(for: .now).addingTimeInterval(Double(minutes.wrappedValue) * 60) },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                minutes.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            }), displayedComponents: .hourAndMinute)
    }
}
