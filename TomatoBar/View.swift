import KeyboardShortcuts
import LaunchAtLogin
import SwiftUI

extension KeyboardShortcuts.Name {
    static let startStopTimer = Self("startStopTimer")
}

private struct LiquidGlassPanel: ViewModifier {
    var cornerRadius: CGFloat = 14
    var interactive = false

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            if interactive {
                content.glassEffect(.regular.interactive(), in: .rect(cornerRadius: cornerRadius))
            } else {
                content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
            }
        } else {
            content
                .background(Color(NSColor.controlBackgroundColor).opacity(0.86))
                .cornerRadius(cornerRadius)
        }
    }
}

private extension View {
    func liquidGlassPanel(cornerRadius: CGFloat = 14, interactive: Bool = false) -> some View {
        modifier(LiquidGlassPanel(cornerRadius: cornerRadius, interactive: interactive))
    }
}

private extension Binding where Value == Int {
    func clamped(to range: ClosedRange<Int>) -> Binding<Int> {
        Binding {
            wrappedValue
        } set: { newValue in
            wrappedValue = Swift.min(Swift.max(newValue, range.lowerBound), range.upperBound)
        }
    }
}

private func aboutPanelIcon() -> NSImage {
    guard
        let iconURL = Bundle.main.url(forResource: "tomatobar", withExtension: "icns"),
        let icon = NSImage(contentsOf: iconURL)
    else {
        return NSImage()
    }

    icon.size = NSSize(width: 64, height: 64)
    return icon
}

private struct NumericStepperRow: View {
    let title: String
    let suffix: String?
    let range: ClosedRange<Int>
    @Binding var value: Int

    private var formatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.allowsFloats = false
        formatter.minimum = NSNumber(value: range.lowerBound)
        formatter.maximum = NSNumber(value: range.upperBound)
        formatter.numberStyle = .none
        return formatter
    }

    private var validatedValue: Binding<Int> {
        $value.clamped(to: range)
    }

    var body: some View {
        Stepper(value: validatedValue, in: range) {
            HStack {
                Text(title)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 3) {
                    TextField("", value: validatedValue, formatter: formatter)
                        .multilineTextAlignment(.trailing)
                        .font(.system(.body).monospacedDigit())
                        .frame(width: 32)
                    if let suffix {
                        Text(suffix)
                    }
                }
                .accessibilityLabel(title)
            }
        }
    }
}

private struct IntervalsView: View {
    @EnvironmentObject var timer: TBTimer
    private var minStr = NSLocalizedString("IntervalsView.min", comment: "min")
    private var minSuffix: String {
        String.localizedStringWithFormat(minStr, 0).replacingOccurrences(of: "0", with: "").trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        VStack(spacing: 8) {
            NumericStepperRow(title: NSLocalizedString("IntervalsView.workIntervalLength.label",
                                                       comment: "Work interval label"),
                              suffix: minSuffix,
                              range: 1 ... 60,
                              value: $timer.workIntervalLength)
            NumericStepperRow(title: NSLocalizedString("IntervalsView.shortRestIntervalLength.label",
                                                       comment: "Short rest interval label"),
                              suffix: minSuffix,
                              range: 1 ... 60,
                              value: $timer.shortRestIntervalLength)
            NumericStepperRow(title: NSLocalizedString("IntervalsView.longRestIntervalLength.label",
                                                       comment: "Long rest interval label"),
                              suffix: minSuffix,
                              range: 1 ... 60,
                              value: $timer.longRestIntervalLength)
            .help(NSLocalizedString("IntervalsView.longRestIntervalLength.help",
                                    comment: "Long rest interval hint"))
            NumericStepperRow(title: NSLocalizedString("IntervalsView.workIntervalsInSet.label",
                                                       comment: "Work intervals in a set label"),
                              suffix: nil,
                              range: 1 ... 10,
                              value: $timer.workIntervalsInSet)
            .help(NSLocalizedString("IntervalsView.workIntervalsInSet.help",
                                    comment: "Work intervals in set hint"))
        }
        .padding(10)
        .frame(maxHeight: .infinity, alignment: .center)
    }
}

private struct SettingsView: View {
    @EnvironmentObject var timer: TBTimer
    @ObservedObject private var launchAtLogin = LaunchAtLogin.observable

    var body: some View {
        VStack(spacing: 8) {
            KeyboardShortcuts.Recorder(for: .startStopTimer) {
                Text(NSLocalizedString("SettingsView.shortcut.label",
                                       comment: "Shortcut label"))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Toggle(isOn: $timer.stopAfterBreak) {
                Text(NSLocalizedString("SettingsView.stopAfterBreak.label",
                                       comment: "Stop after break label"))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.toggleStyle(.switch)
            Toggle(isOn: $timer.showTimerInMenuBar) {
                Text(NSLocalizedString("SettingsView.showTimerInMenuBar.label",
                                       comment: "Show timer in menu bar label"))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.toggleStyle(.switch)
                .onChange(of: timer.showTimerInMenuBar) { _ in
                    timer.updateTimeLeft()
                }
            Toggle(isOn: $launchAtLogin.isEnabled) {
                Text(NSLocalizedString("SettingsView.launchAtLogin.label",
                                       comment: "Launch at login label"))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.toggleStyle(.switch)
        }
        .padding(10)
        .frame(maxHeight: .infinity, alignment: .center)
    }
}

private struct VolumeSlider: View {
    @Binding var volume: Double

    var body: some View {
        Slider(value: $volume, in: 0...2) {
            Text(String(format: "%.1f", volume))
        }.gesture(TapGesture(count: 2).onEnded({
            volume = 1.0
        }))
    }
}

private struct SoundsView: View {
    @EnvironmentObject var player: TBPlayer

    private var columns = [
        GridItem(.flexible()),
        GridItem(.fixed(110))
    ]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 16) {
            Text(NSLocalizedString("SoundsView.isWindupEnabled.label",
                                   comment: "Windup label"))
            VolumeSlider(volume: $player.windupVolume)
            Text(NSLocalizedString("SoundsView.isDingEnabled.label",
                                   comment: "Ding label"))
            VolumeSlider(volume: $player.dingVolume)
            Text(NSLocalizedString("SoundsView.isTickingEnabled.label",
                                   comment: "Ticking label"))
            VolumeSlider(volume: $player.tickingVolume)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 18)
        .frame(maxHeight: .infinity, alignment: .center)
    }
}

private enum ChildView: Int, CaseIterable {
    case intervals, settings, sounds

    var title: String {
        switch self {
        case .intervals:
            NSLocalizedString("TBPopoverView.intervals.label", comment: "Intervals label")
        case .settings:
            NSLocalizedString("TBPopoverView.settings.label", comment: "Settings label")
        case .sounds:
            NSLocalizedString("TBPopoverView.sounds.label", comment: "Sounds label")
        }
    }
}

private struct PopoverTabPicker: View {
    @Binding var selection: ChildView
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection

    private let tabHeight: CGFloat = 29

    var body: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer {
                glassTabs
                    .frame(height: tabHeight)
                    .padding(3)
            }
            .background(Color.primary.opacity(0.10), in: Capsule())
        } else {
            Picker("", selection: $selection) {
                ForEach(ChildView.allCases, id: \.self) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .frame(maxWidth: .infinity)
        }
    }

    @available(macOS 26.0, *)
    private var glassTabs: some View {
        GeometryReader { geometry in
            let tabWidth = geometry.size.width / CGFloat(ChildView.allCases.count)
            let direction: CGFloat = layoutDirection == .rightToLeft ? -1 : 1

            ZStack(alignment: .leading) {
                selectionBubble(tabWidth: tabWidth)
                    .offset(x: tabWidth * CGFloat(selection.rawValue) * direction)
                    .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.88),
                               value: selection)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)

                HStack(spacing: 0) {
                    ForEach(ChildView.allCases, id: \.self) { tab in
                        Button {
                            selection = tab
                        } label: {
                            Text(tab.title)
                                .font(.system(size: 12, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(width: tabWidth, height: tabHeight)
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selection == tab ? .isSelected : [])
                    }
                }
            }
        }
    }

    @available(macOS 26.0, *)
    private func selectionBubble(tabWidth: CGFloat) -> some View {
        KeyframeAnimator(initialValue: CGFloat.zero, trigger: selection) { amount in
            let lift = reduceMotion ? 0 : min(max(amount, 0), 1)

            Capsule()
                .fill(Color.primary.opacity(0.12 * (1 - lift)))
                .frame(width: tabWidth - 4 + 12 * lift, height: tabHeight - 1 + 10 * lift)
                .glassEffect(.regular, in: .capsule)
                .frame(width: tabWidth, height: tabHeight)
                .offset(y: -4 * lift)
        } keyframes: { _ in
            KeyframeTrack(\.self) {
                CubicKeyframe(1, duration: 0.11)
                CubicKeyframe(0.85, duration: 0.10)
                CubicKeyframe(0, duration: 0.17)
            }
        }
    }
}

struct TBPopoverView: View {
    @ObservedObject var timer: TBTimer
    @State private var buttonHovered = false
    @State private var activeChildView = ChildView.intervals

    private var startLabel = NSLocalizedString("TBPopoverView.start.label", comment: "Start label")
    private var stopLabel = NSLocalizedString("TBPopoverView.stop.label", comment: "Stop label")

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                timer.startStop()
                TBStatusItem.shared.closePopover(nil)
            } label: {
                Text(timer.timer != nil ?
                     (buttonHovered ? stopLabel : timer.timeLeftString) :
                        startLabel)
                    .font(.system(.body).monospacedDigit())
                    .frame(maxWidth: .infinity)
            }
            .onHover { over in
                buttonHovered = over
            }
            .controlSize(.large)
            .modifier(PrimaryActionButton())
            .keyboardShortcut(.defaultAction)

            PopoverTabPicker(selection: $activeChildView)

            Group {
                switch activeChildView {
                case .intervals:
                    IntervalsView().environmentObject(timer)
                case .settings:
                    SettingsView().environmentObject(timer)
                case .sounds:
                    SoundsView().environmentObject(timer.player)
                }
            }
            .frame(height: 150)
            .liquidGlassPanel()

            VStack(spacing: 2) {
                Button {
                    NSApp.activate(ignoringOtherApps: true)
                    NSApp.orderFrontStandardAboutPanel(options: [
                        .applicationIcon: aboutPanelIcon()
                    ])
                } label: {
                    Label(NSLocalizedString("TBPopoverView.about.label",
                                            comment: "About label"),
                          systemImage: "info.circle")
                    Spacer()
                    Text("⌘ A").foregroundColor(.gray)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("a")
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                Button {
                    NSApplication.shared.terminate(self)
                } label: {
                    Label(NSLocalizedString("TBPopoverView.quit.label",
                                            comment: "Quit label"),
                          systemImage: "power")
                    Spacer()
                    Text("⌘ Q").foregroundColor(.gray)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("q")
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            }
            .liquidGlassPanel(cornerRadius: 12, interactive: true)
        }
        #if DEBUG
            /*
             After several hours of Googling and trying various StackOverflow
             recipes I still haven't figured a reliable way to auto resize
             popover to fit all it's contents (pull requests are welcome!).
             The following code block is used to determine the optimal
             geometry of the popover.
             */
            .overlay(
                GeometryReader { proxy in
                    debugSize(proxy: proxy)
                }
            )
        #endif
            /* Use values from GeometryReader */
//            .frame(width: 240, height: 276)
            .frame(height: 308)
            .padding(12)
    }
}

private struct PrimaryActionButton: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.buttonStyle(.glassProminent)
        } else if #available(macOS 12.0, *) {
            content.buttonStyle(.borderedProminent)
        } else {
            content.buttonStyle(DefaultButtonStyle())
        }
    }
}

#if DEBUG
    func debugSize(proxy: GeometryProxy) -> some View {
        print("Optimal popover size:", proxy.size)
        return Color.clear
    }
#endif
