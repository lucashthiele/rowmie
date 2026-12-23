import SwiftUI

struct OnboardingWelcomeStep: View {
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            Spacer(minLength: RW.Space.s10)
            Image(systemName: "figure.rowing")
                .font(.system(size: 56))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(RW.Palette.accent)
                .accessibilityHidden(true)
            Text("Rowmie")
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text("Build an indoor rowing Plan, train with voice guidance and follow your pace as it improves.")
                .font(.title3)
                .foregroundStyle(RW.Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct OnboardingHealthStep: View {
    var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "heart.text.square", title: String(localized: "Apple Health"),
                             message: String(localized: "Rowmie uses Apple Health to work out your Heart Rate Zones and record your Workouts."))
            VStack(alignment: .leading, spacing: RW.Space.s4) {
                OnboardingInfoRow(symbol: "eye", title: String(localized: "We read"),
                                  detail: String(localized: "Resting HR, max HR or age, and weight."))
                Divider().overlay(RW.Palette.separator)
                OnboardingInfoRow(symbol: "square.and.pencil", title: String(localized: "We save"),
                                  detail: String(localized: "Your indoor rowing Workout."))
            }
            .rwCard()
            if vm.health == .denied {
                OnboardingNotice(title: String(localized: "Access denied"),
                                 message: String(localized: "Without Health, you enter your resting and max HR by hand and your Workouts are not saved to the Health app. You can change this in iOS Settings."))
            }
        }
    }
}

struct OnboardingHRProfileStep: View {
    @Bindable var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "heart.fill", title: String(localized: "HR profile"),
                             message: vm.hrFromHealth
                                ? String(localized: "We filled this in from Apple Health. Confirm or adjust.")
                                : String(localized: "Enter your resting HR and max HR, or use your age."),
                             tint: RW.Palette.zone5)
            VStack(spacing: 0) {
                Stepper(value: $vm.restingHR, in: 30...120) {
                    LabeledContent("Resting HR") {
                        Text("\(vm.restingHR) bpm").monospacedDigit()
                    }
                }
                .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                Toggle("Calculate from age", isOn: $vm.useAge)
                    .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                if vm.useAge {
                    LabeledContent("Age") {
                        TextField("years", text: $vm.ageText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    .frame(minHeight: RW.Size.tap)
                } else {
                    Stepper(value: $vm.maxHR, in: 120...230) {
                        LabeledContent("Max HR") {
                            Text("\(vm.maxHR) bpm").monospacedDigit()
                        }
                    }
                    .frame(minHeight: RW.Size.tap)
                }
            }
            .font(.body)
            .foregroundStyle(RW.Palette.ink)
            .rwCard()

            if vm.hrIsValid {
                Text("Your Heart Rate Zones").font(.title3.weight(.semibold))
                    .foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                OnboardingZoneList(zones: vm.zones)
            } else {
                Label("Check the values: max HR must be higher than resting HR.",
                      systemImage: "exclamationmark.circle")
                    .font(.subheadline).foregroundStyle(RW.Palette.danger)
            }
        }
    }
}

struct OnboardingRowerStep: View {
    var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "antenna.radiowaves.left.and.right", title: String(localized: "Rower"),
                             message: String(localized: "Rowmie uses Bluetooth to read pace, distance and stroke rate straight from your Rower."))
            if !vm.bluetoothEnabled {
                OnboardingNotice(title: String(localized: "Bluetooth is off"),
                                 message: String(localized: "Turn on Bluetooth to search for the Rower. You can also connect later."))
            } else if vm.bluetooth == .denied {
                OnboardingNotice(title: String(localized: "Bluetooth access denied"),
                                 message: String(localized: "Without Bluetooth, Rowmie cannot read the Rower and the Workout records no pace or distance. Allow it in iOS Settings."))
            } else if vm.isSearchingRower {
                HStack(spacing: RW.Space.s3) {
                    ProgressView()
                    Text("Searching for the Rower…").font(.body).foregroundStyle(RW.Palette.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .rwCard()
                .accessibilityElement(children: .combine)
            } else if vm.rowerFound {
                Label("Rower found", systemImage: "checkmark.circle.fill")
                    .font(.headline).foregroundStyle(RW.Palette.positive)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .rwCard()
            }
        }
    }
}

struct OnboardingCalendarStep: View {
    @Bindable var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "calendar.badge.clock", title: String(localized: "Apple Calendar"),
                             message: String(localized: "Optional. We add your Sessions to your calendar, at the time you choose."))
            DatePicker("Default time", selection: $vm.eventTime, displayedComponents: .hourAndMinute)
                .font(.body)
                .foregroundStyle(RW.Palette.ink)
                .frame(minHeight: RW.Size.tap)
                .rwCard()
            if vm.calendar == .denied {
                OnboardingNotice(title: String(localized: "Access denied"),
                                 message: String(localized: "Without Calendar, your Sessions do not show up as events. The Plan still works as usual."))
            }
        }
    }
}

struct OnboardingReferencePaceStep: View {
    @Bindable var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "stopwatch", title: String(localized: "Reference Pace"),
                             message: String(localized: "Every Target in your Plan is based on the Reference Pace. Choose how to set it."),
                             tint: RW.Palette.lake)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: RW.Space.s3) { options }
                VStack(spacing: RW.Space.s3) { options }
            }
            if vm.referenceChoice == .manualTime {
                HStack {
                    Text("2000 m time").foregroundStyle(RW.Palette.ink)
                    Spacer()
                    Picker("Minutes", selection: $vm.manualMinutes) {
                        ForEach(5...15, id: \.self) { Text("\($0) min").tag($0) }
                    }
                    Picker("Seconds", selection: $vm.manualSeconds) {
                        ForEach(Array(stride(from: 0, to: 60, by: 5)), id: \.self) { Text(String(format: "%02d s", $0)).tag($0) }
                    }
                }
                .font(.body)
                .rwCard()
            }
            Text("While there is no Reference Pace, the first Workout is the Test Session.")
                .font(.footnote).foregroundStyle(RW.Palette.ink2)
        }
    }

    @ViewBuilder private var options: some View {
        optionCard(.testSession, symbol: "stopwatch", title: String(localized: "Do the Test Session"), badge: String(localized: "Default"))
        optionCard(.manualTime, symbol: "pencil", title: String(localized: "Enter my 2000 m time"), badge: nil)
    }

    private func optionCard(_ choice: OnboardingReferenceChoice, symbol: String, title: String, badge: String?) -> some View {
        let selected = vm.referenceChoice == choice
        return Button { withAnimation(.snappy) { vm.referenceChoice = choice } } label: {
            VStack(alignment: .leading, spacing: RW.Space.s2) {
                HStack {
                    Image(systemName: symbol).foregroundStyle(RW.Palette.lake)
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? RW.Palette.lake : RW.Palette.ink3)
                }
                Text(title).font(.headline).foregroundStyle(RW.Palette.ink)
                    .multilineTextAlignment(.leading)
                if let badge {
                    Text(badge).font(.footnote.weight(.semibold))
                        .foregroundStyle(RW.Palette.onLake)
                        .padding(.horizontal, RW.Space.s2).padding(.vertical, RW.Space.s1)
                        .background(RW.Palette.lake, in: .capsule)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
            .rwCard()
            .overlay {
                RoundedRectangle(cornerRadius: RW.Radius.md, style: .continuous)
                    .strokeBorder(selected ? RW.Palette.lake : .clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title + (badge.map { ", \($0)" } ?? ""))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

struct OnboardingFirstPlanStep: View {
    var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "calendar", title: String(localized: "First Plan"),
                             message: String(localized: "All set. Choose a Plan Template from the Catalog and spread the Sessions over your days."))
            if vm.referenceChoice == .testSession {
                Label("Your first Workout will be the Test Session.", systemImage: "stopwatch")
                    .font(.subheadline).foregroundStyle(RW.Palette.lake)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(RW.Space.s4)
                    .background(RW.Palette.lakeSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
            }
        }
    }
}
