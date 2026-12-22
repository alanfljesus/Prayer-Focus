import SwiftUI
import FamilyControls
import ManagedSettings
import Combine

private let lavender = Color(red: 0.81, green: 0.72, blue: 1)
private let night = Color(red: 0.046, green: 0.055, blue: 0.13)
private let muted = Color(red: 0.80, green: 0.80, blue: 0.89)
private let peach = Color(red: 1, green: 0.76, blue: 0.56)

private struct Sky: View {
    var body: some View {
        GeometryReader { box in
            let width = box.size.width
            let height = max(460, width * 0.77)
            ZStack(alignment: .topLeading) {
                night
                Image("Twilight").resizable()
                    .frame(width: width * 2.15, height: height)
                    .offset(x: -width * 0.79)
                LinearGradient(colors: [night.opacity(0.87), .clear],
                               startPoint: .leading, endPoint: .trailing)
                LinearGradient(stops: [.init(color: .clear, location: 0.66),
                                       .init(color: night, location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            .frame(width: width, height: height, alignment: .topLeading)
            .clipped()
        }
        .ignoresSafeArea()
    }
}

private struct PrayerButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).foregroundStyle(night)
            .padding(.horizontal, 24).padding(.vertical, 15)
            .background(lavender, in: Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

private extension View {
    func panel() -> some View {
        self.padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.065), in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.13)))
    }
}

struct PrayerHome: View {
    @StateObject private var model = PrayerModel()
    @Environment(\.scenePhase) private var phase
    @AppStorage("showPrompt") private var guided = true
    @State private var showSettings = false
    @State private var showHistory = false
    private let clock = Timer.publish(every: 20, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            night.ignoresSafeArea()
            Sky()
            ScrollView {
                VStack(spacing: 16) {
                    header
                    hero
                    appPanel
                    streak
                    VerseView(day: model.day, closing: model.day.prayed).padding(.top, 10)
                }
                .frame(maxWidth: 580).padding(.horizontal, 20).padding(.vertical, 12)
                .frame(maxWidth: .infinity)
            }
        }
        .onAppear { model.refresh() }
        .onChange(of: phase) { next in if next == .active { model.refresh() } }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            model.refresh()
        }
        .onReceive(clock) { _ in
            if phase == .active && model.day.today != FocusGate.day.today { model.refresh() }
        }
        .sheet(isPresented: $model.picking) {
            NavigationStack {
                FamilyActivityPicker(selection: $model.pending)
                    .navigationTitle("Choose apps").navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { model.picking = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") { model.saveSelection() }
                        }
                    }
            }.tint(lavender)
        }
        .sheet(isPresented: $showSettings) { preferences }
        .sheet(isPresented: $showHistory) { HistoryView(day: model.day) }
        .fullScreenCover(isPresented: Binding(
            get: { model.flow != nil },
            set: { if !$0 { model.flow = nil } }
        )) {
            PrayerSession(model: model, guided: guided)
        }
        .alert("App blocking", isPresented: Binding(
            get: { model.problem != nil }, set: { if !$0 { model.problem = nil } }
        )) { Button("OK", role: .cancel) {} } message: { Text(model.problem ?? "") }
    }

    private var header: some View {
        HStack {
            Image(systemName: "cross.fill").font(.title2).foregroundStyle(lavender)
            Text("Prayer Focus").font(.system(.title2, design: .serif, weight: .semibold))
            Spacer()
            Button { showSettings = true } label: {
                Image(systemName: "gearshape").frame(width: 44, height: 44)
                    .background(.white.opacity(0.1), in: Circle())
            }.accessibilityLabel("Settings")
        }.foregroundStyle(.white)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(model.day.now.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                .font(.caption2.bold()).tracking(1.8).foregroundStyle(lavender)
            (Text(model.day.prayed ? "Go in " : "Pause and ") +
                Text(model.day.prayed ? "peace." : "pray.").italic().foregroundColor(lavender))
                .font(.system(size: 43, weight: .medium, design: .serif)).minimumScaleFactor(0.68)
                .lineLimit(1)
            Text(subtitle).font(.subheadline).lineSpacing(4).frame(maxWidth: 225, alignment: .leading)
            Button {
                model.flow = .praying
            } label: {
                Label(model.day.prayed ? "Pray again" : "Begin prayer", systemImage: "hands.sparkles")
            }.buttonStyle(PrayerButton()).padding(.top, 4)
        }.frame(maxWidth: .infinity, minHeight: 265, alignment: .leading)
    }

    private var subtitle: String {
        if model.enabled {
            return model.day.prayed ? "Your apps are open until midnight." : "Take a moment with God to unlock your apps."
        }
        return model.day.prayed ? "You’ve made time for prayer today." : "Choose the apps you want to pause until you pray."
    }

    private var appPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(model.enabled ? (model.day.prayed ? "Unlocked apps" : "Locked apps") : "App blocking",
                      systemImage: model.enabled && !model.day.prayed ? "lock.fill" : "lock.open")
                    .font(.headline)
                Spacer()
                if model.enabled {
                    Button("Manage") { Task { await model.chooseApps() } }
                        .font(.subheadline.weight(.medium)).foregroundStyle(lavender)
                }
            }
            if model.enabled {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(Array(model.selection.applicationTokens), id: \.self) { token in
                            Label(token).labelStyle(.iconOnly).scaleEffect(1.35).frame(width: 42, height: 46)
                        }
                        if !model.selection.categoryTokens.isEmpty {
                            Label("\(model.selection.categoryTokens.count) categories", systemImage: "square.grid.2x2")
                        }
                        if !model.selection.webDomainTokens.isEmpty {
                            Label("\(model.selection.webDomainTokens.count) websites", systemImage: "globe")
                        }
                    }.font(.subheadline)
                }
            } else {
                Text("Allow Screen Time access to pause selected apps when you open them.")
                    .font(.subheadline).foregroundStyle(muted)
                Button {
                    Task { await model.chooseApps() }
                } label: {
                    Label(model.authorizing ? "Requesting access…" : "Choose apps", systemImage: "plus.circle")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(PrayerButton()).disabled(model.authorizing)
            }
        }.panel()
    }

    private var streak: some View {
        Button { showHistory = true } label: {
            VStack(spacing: 18) {
                HStack {
                    Image(systemName: "flame").foregroundStyle(peach)
                    Text("Prayer streak").font(.headline)
                    Spacer()
                    Text("\(model.day.streak) \(model.day.streak == 1 ? "day" : "days")")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(peach)
                }
                HStack(spacing: 3) {
                    ForEach(model.day.week, id: \.self) { date in
                        let today = model.day.key(date) == model.day.today
                        let prayed = model.day.history.contains(model.day.key(date))
                        VStack(spacing: 9) {
                            Text(date.formatted(.dateTime.weekday(.abbreviated)))
                                .font(.caption2).foregroundStyle(today ? lavender : muted)
                            ZStack {
                                Circle().fill(prayed ? lavender : .clear)
                                Circle().stroke(today ? lavender : .white.opacity(0.24), lineWidth: 1.4)
                                if prayed { Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(night) }
                                else if today { Circle().fill(lavender).frame(width: 7, height: 7) }
                            }.frame(width: 28, height: 28)
                        }.frame(maxWidth: .infinity)
                    }
                }
            }.panel()
        }.buttonStyle(.plain).accessibilityHint("View prayer history")
    }

    private var preferences: some View {
        NavigationStack {
            Form {
                Toggle("Prayer prompts", isOn: $guided)
                Section("Screen Time") {
                    Text(model.enabled ? "Daily blocking is on." : "Blocking is off. Choose apps on the home screen to set it up.")
                    if model.count > 0 {
                        Button("Stop blocking and clear selection", role: .destructive) {
                            FocusGate.stop()
                            model.refresh()
                            showSettings = false
                        }
                    }
                }
                Section("Privacy") {
                    Text("Your prayer dates, preferences and Screen Time choices stay on this device. Nothing is recorded while you pray.")
                    Text("Scripture from the King James Version.")
                }
            }.navigationTitle("Settings")
                .toolbar { Button("Done") { showSettings = false } }
        }.tint(lavender)
    }
}

private struct VerseView: View {
    let day: PrayerDay
    let closing: Bool

    var body: some View {
        let verse = Readings.verses[day.dailyIndex(count: Readings.verses.count)]
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Rectangle().frame(width: 52, height: 1).opacity(0.35)
                Image(systemName: "book")
                Rectangle().frame(width: 52, height: 1).opacity(0.35)
            }.foregroundStyle(lavender).accessibilityHidden(true)
            Text("“" + (closing ? verse.text : "Be still, and know that I am God.") + "”")
                .font(.system(.title3, design: .serif)).italic().lineSpacing(4)
            Text((closing ? verse.reference : "Psalm 46:10").uppercased())
                .font(.caption2.weight(.semibold)).tracking(2).foregroundStyle(lavender)
        }.multilineTextAlignment(.center).padding(.bottom, 18)
    }
}

private struct PrayerSession: View {
    @ObservedObject var model: PrayerModel
    let guided: Bool
    @State private var advance = 0
    @State private var expand = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var complete: Bool { model.flow == .complete }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            night.ignoresSafeArea()
            Sky().blur(radius: 15).opacity(0.43)
            GeometryReader { bounds in
                ScrollView {
                    VStack(spacing: 24) {
                        ZStack {
                            Circle().stroke(lavender.opacity(0.3)).frame(width: 128, height: 128)
                                .scaleEffect(expand ? 1.12 : 1)
                            Circle().fill(lavender.opacity(0.2)).frame(width: 104, height: 104)
                            Image(systemName: complete ? "checkmark" : "hands.sparkles")
                                .font(.system(size: 38, weight: .light))
                        }.foregroundStyle(lavender).accessibilityHidden(true)
                        Text(complete ? "Prayer complete" : "A moment with God")
                            .font(.system(.largeTitle, design: .serif)).accessibilityAddTraits(.isHeader)
                        if complete {
                            Text(model.enabled ? "Your apps are open until midnight." : "May God’s peace be with you today.")
                            Label("\(model.day.streak)-day streak", systemImage: "flame.fill")
                                .foregroundStyle(peach).font(.headline)
                            VerseView(day: model.day, closing: true)
                            Button("Done") { model.flow = nil }.buttonStyle(PrayerButton())
                        } else {
                            if guided {
                                let start = model.day.dailyIndex(count: Readings.prompts.count)
                                Text(Readings.prompts[(start + advance) % Readings.prompts.count])
                                    .lineSpacing(5).font(.title3)
                                Button("Next prompt") { advance += 1 }.foregroundStyle(lavender)
                            } else {
                                Text("Take a slow breath and pray in your own words. Stay as long as you like.")
                                    .font(.title3)
                            }
                            Button { model.complete() } label: {
                                Label("I’ve prayed", systemImage: "checkmark")
                            }.buttonStyle(PrayerButton()).padding(.top, 12)
                        }
                    }
                    .multilineTextAlignment(.center).padding(.horizontal, 28).padding(.vertical, 64)
                    .frame(maxWidth: .infinity, minHeight: bounds.size.height)
                }
            }
            Button { model.flow = nil } label: {
                Image(systemName: "xmark").frame(width: 44, height: 44)
                    .background(.white.opacity(0.1), in: Circle())
            }.padding(12).foregroundStyle(.white).accessibilityLabel("Close")
        }.onAppear {
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 3.5).repeatForever(autoreverses: true)) { expand = true }
            }
        }
    }
}

private struct HistoryView: View {
    let day: PrayerDay
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Days in prayer") {
                    if day.history.isEmpty {
                        Text("Your first day will appear here after you pray.").foregroundStyle(.secondary)
                    }
                    ForEach(day.history.sorted(by: >), id: \.self) { key in
                        Label(key, systemImage: "checkmark.circle.fill").foregroundStyle(lavender)
                    }
                }
            }.navigationTitle("Prayer history")
                .toolbar { Button("Done") { dismiss() } }
        }.tint(lavender)
    }
}
