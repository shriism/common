import CommonCore
import MapKit
import SwiftUI

struct ChoiceAnswer: View {
    let answer: String
    let tint: Color
    let session: Session
    @State private var options: [String]
    @State private var picked: String?

    init(answer: String, wrong: [String], tint: Color, session: Session) {
        self.answer = answer; self.tint = tint; self.session = session
        _options = State(initialValue: ([answer] + wrong).shuffled())
    }

    var body: some View {
        VStack(spacing: 12) {
            ForEach(options, id: \.self) { option in
                Button {
                    picked = option
                    session.answer(option == answer ? .knew : .missed, given: option)
                } label: {
                    HStack {
                        Text(option).frame(maxWidth: .infinity, alignment: .leading).multilineTextAlignment(.leading)
                        if session.verdict != nil, option == answer {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        } else if picked == option {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                        }
                    }
                }
                .buttonStyle(ActionStyle(.row))
                .opacity(session.verdict == nil || option == answer || option == picked ? 1 : 0.45)
                .accessibilityIdentifier("option")
            }
            if session.verdict == nil {
                SkipButton(tint: tint, session: session)
            }
        }
        .disabled(session.verdict != nil)
    }
}

struct SkipButton: View {
    var title = "Don't know"
    let tint: Color
    let session: Session

    var body: some View {
        Button(title) { session.skip() }
            .buttonStyle(ActionStyle(.plain))
            .accessibilityIdentifier("skip")
    }
}

private struct AnswerField: View {
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var submit: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(.secondary))
            .font(.title3.weight(.semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
            .keyboardType(keyboard)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.words)
            .submitLabel(.done)
            .focused($focused)
            .onSubmit { submit(); focused = !text.isEmpty || keyboard == .default }
            .onAppear { focused = true }
            .accessibilityLabel(placeholder)
            .accessibilityIdentifier("field")
    }
}

private func isBlank(_ text: String) -> Bool { text.trimmingCharacters(in: .whitespaces).isEmpty }

struct TypedAnswer: View {
    let accepted: [String]
    let tint: Color
    let session: Session
    @State private var text = ""

    var body: some View {
        if session.verdict == nil {
            VStack(spacing: 12) {
                AnswerField(placeholder: "Answer", text: $text, submit: check)
                Button("Check", action: check).buttonStyle(ActionStyle(.filled(tint))).disabled(isBlank(text))
                SkipButton(tint: tint, session: session)
            }
        } else {
            Text(accepted[0]).font(.title2.bold()).foregroundStyle(.primary)
        }
    }

    private func check() {
        guard !isBlank(text) else { return }
        session.answer(AnswerChecker.matches(text, accepted: accepted) ? .knew : .missed, given: text)
    }
}

struct NumberAnswer: View {
    let value: Double
    let tolerance: Double
    let unit: String
    let tint: Color
    let session: Session
    @State private var text = ""

    private func show(_ number: Double) -> String { number.formatted(.number.grouping(.never)) + unit }

    var body: some View {
        if session.verdict == nil {
            VStack(alignment: .leading, spacing: 12) {
                AnswerField(placeholder: unit.isEmpty ? "Answer" : "Answer in \(unit)", text: $text, keyboard: .decimalPad, submit: check)
                if tolerance >= 1 {
                    Text("± \(show(tolerance))").font(.subheadline).foregroundStyle(.secondary)
                }
                Button("Check", action: check).buttonStyle(ActionStyle(.filled(tint))).disabled(AnswerChecker.parseNumber(text) == nil)
                SkipButton(tint: tint, session: session)
            }
        } else {
            Text(show(value)).font(.title2.bold()).foregroundStyle(.primary)
        }
    }

    private func check() {
        guard let number = AnswerChecker.parseNumber(text) else { return }
        session.answer(Grader.number(number, value: value, tolerance: tolerance), given: show(number))
    }
}

struct ListAnswer: View {
    let items: [[String]]
    let tint: Color
    let session: Session
    @State private var text = ""
    @State private var found: Set<Int> = []
    @State private var note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if session.verdict == nil {
                AnswerField(placeholder: "Name one", text: $text, submit: add)
                HStack {
                    Text("\(found.count)/\(items.count)").font(.headline.monospacedDigit())
                    Spacer()
                    if let note { Text(note).font(.subheadline) }
                }
                .foregroundStyle(.primary)
            }
            FlowLayout {
                ForEach(items.indices, id: \.self) { i in
                    if found.contains(i) || session.verdict != nil {
                        Label(items[i][0], systemImage: found.contains(i) ? "checkmark" : "xmark")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .foregroundStyle(found.contains(i) ? Color.green : .secondary)
                            .background(Color(.secondarySystemGroupedBackground), in: .capsule)
                            .accessibilityLabel(items[i][0] + (found.contains(i) ? ", found" : ", missed"))
                    }
                }
            }
            if session.verdict == nil {
                Button("Add", action: add).buttonStyle(ActionStyle(.filled(tint))).disabled(isBlank(text))
                Button(found.isEmpty ? "Don't know" : "Finish") { finish() }
                    .buttonStyle(ActionStyle(.plain))
                    .accessibilityIdentifier("skip")
            }
        }
        .animation(.snappy, value: found)
    }

    private func add() {
        guard !isBlank(text) else { return }
        if let match = AnswerChecker.matchIndex(text, in: items, excluding: found) {
            found.insert(match)
            note = nil
        } else {
            let known = AnswerChecker.matchIndex(text, in: items, excluding: []) != nil
            note = known ? "Already added" : "Not on the list"
        }
        text = ""
        if found.count == items.count { finish() }
    }

    private func finish() {
        if found.isEmpty { session.skip() } else { session.answer(Grader.list(found: found.count, of: items.count)) }
    }
}

struct OrderAnswer: View {
    let items: [String]
    let tint: Color
    let session: Session
    @State private var shuffled: [String]
    @State private var chosen: [String] = []

    init(items: [String], tint: Color, session: Session) {
        self.items = items; self.tint = tint; self.session = session
        var order = items.shuffled()
        while order == items { order.shuffle() }
        _shuffled = State(initialValue: order)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if session.verdict == nil {
                Text("Tap in order").font(.subheadline).foregroundStyle(.secondary)
                ForEach(shuffled, id: \.self) { item in
                    let place = chosen.firstIndex(of: item)
                    Button { toggle(item) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: place.map { "\($0 + 1).circle.fill" } ?? "circle")
                                .font(.title3).foregroundStyle(place == nil ? Color(.tertiaryLabel) : tint)
                            Text(item).frame(maxWidth: .infinity, alignment: .leading).multilineTextAlignment(.leading)
                        }
                    }
                    .buttonStyle(ActionStyle(.row))
                    .accessibilityValue(place.map { "Position \($0 + 1)" } ?? "Not placed")
                    .accessibilityIdentifier("item")
                }
                Button("Check") {
                    session.answer(Grader.order(chosen, correct: items))
                }
                .buttonStyle(ActionStyle(.filled(tint)))
                .disabled(chosen.count < items.count)
                SkipButton(tint: tint, session: session)
            } else {
                ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        Text("\(i + 1)").font(.headline.monospacedDigit()).frame(width: 24)
                        Text(item).font(.headline)
                        Spacer()
                        if chosen.count == items.count {
                            Image(systemName: chosen[i] == item ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundStyle(chosen[i] == item ? .green : .red)
                        }
                    }
                    .foregroundStyle(.primary)
                }
            }
        }
    }

    private func toggle(_ item: String) {
        if let place = chosen.firstIndex(of: item) { chosen.removeSubrange(place...) } else { chosen.append(item) }
    }
}

struct SortAnswer: View {
    let groups: [Question.Group]
    let tint: Color
    let session: Session
    @State private var queue: [String]
    @State private var placed: [String: String] = [:]

    init(groups: [Question.Group], tint: Color, session: Session) {
        self.groups = groups; self.tint = tint; self.session = session
        _queue = State(initialValue: groups.flatMap(\.items).shuffled())
    }

    private var current: String? { queue.first { placed[$0] == nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if session.verdict == nil, let current {
                VStack(spacing: 6) {
                    Text(current).font(.title2.bold()).multilineTextAlignment(.center)
                    Text("\(placed.count + 1)/\(queue.count)").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                }
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, minHeight: 120)
                .id(current)
                .transition(.push(from: .trailing))
                ForEach(groups, id: \.name) { group in
                    Button(group.name) { place(current, in: group.name) }
                        .buttonStyle(ActionStyle(.row))
                        .accessibilityIdentifier("group")
                }
                SkipButton(tint: tint, session: session)
            } else {
                ForEach(groups, id: \.name) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(group.name).font(.headline)
                        ForEach(group.items, id: \.self) { item in
                            Label {
                                Text(item)
                            } icon: {
                                if let answer = placed[item] {
                                    let right = answer == group.name
                                    Image(systemName: right ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(right ? .green : .red)
                                } else {
                                    Image(systemName: "circle").foregroundStyle(.tertiary)
                                }
                            }
                        }
                    }
                    .foregroundStyle(.primary)
                }
            }
        }
        .animation(.snappy(duration: 0.25), value: placed)
    }

    private func place(_ item: String, in group: String) {
        placed[item] = group
        guard placed.count == queue.count else { return }
        let wrong = groups.flatMap { group in group.items.filter { placed[$0] != group.name } }.count
        session.answer(Grader.sort(wrong: wrong, of: queue.count))
    }
}

/// Explain it in your own words, then judge yourself against a model answer.
struct RecallAnswer: View {
    let answer: String
    let tint: Color
    let session: Session
    @State private var revealed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if revealed || session.verdict != nil {
                Text(answer).font(.title3).foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true).padding(.bottom, 8)
            }
            if session.verdict == nil {
                if revealed {
                    Button("Got it") { session.answer(.knew) }.buttonStyle(ActionStyle(.filled(tint)))
                    Button("Partly") { session.answer(.shaky) }.buttonStyle(ActionStyle(.row))
                    Button("Missed") { session.answer(.missed) }.buttonStyle(ActionStyle(.row))
                        .accessibilityIdentifier("skip")
                } else {
                    Text("Answer in your head").font(.subheadline).foregroundStyle(.secondary)
                    Button("Reveal") { revealed = true }.buttonStyle(ActionStyle(.filled(tint)))
                        .accessibilityIdentifier("reveal")
                }
            }
        }
        .animation(.snappy, value: revealed)
    }
}

struct MapAnswer: View {
    let latitude: Double
    let longitude: Double
    let radiusKm: Double
    let tint: Color
    let session: Session
    @State private var pin: CLLocationCoordinate2D?
    @State private var camera: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 15, longitude: 0), span: MKCoordinateSpan(latitudeDelta: 140, longitudeDelta: 180)))

    private var target: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }

    var body: some View {
        VStack(spacing: 0) {
            MapReader { proxy in
                // Satellite imagery carries no place names, so it can't give the answer away.
                Map(position: $camera, interactionModes: [.pan, .zoom]) {
                    if let pin { Marker("You", systemImage: "hand.point.up.left.fill", coordinate: pin).tint(.orange) }
                    if session.verdict != nil {
                        MapCircle(center: target, radius: radiusKm * 1000).foregroundStyle(.green.opacity(0.35)).stroke(.white, lineWidth: 2)
                        Marker("Here", systemImage: "checkmark", coordinate: target).tint(.green)
                    }
                }
                .mapStyle(.imagery(elevation: .flat))
                .onTapGesture { point in
                    if session.verdict == nil { pin = proxy.convert(point, from: .local) }
                }
                .accessibilityIdentifier("map")
            }
            if session.verdict == nil {
                HStack {
                    Button("Don't know") { reveal(nil) }.buttonStyle(ActionStyle(.plain)).accessibilityIdentifier("skip")
                    Button("Check") {
                        guard let pin else { return }
                        let km = AnswerChecker.distanceKm(pin.latitude, pin.longitude, latitude, longitude)
                        reveal(Grader.map(distanceKm: km, radiusKm: radiusKm))
                    }
                    .disabled(pin == nil)
                }
                .buttonStyle(ActionStyle(.filled(tint)))
                .padding(16)
            }
        }
    }

    private func reveal(_ outcome: Outcome?) {
        if let outcome { session.answer(outcome) } else { session.skip() }
        withAnimation {
            camera = .region(MKCoordinateRegion(center: target, latitudinalMeters: radiusKm * 8000, longitudinalMeters: radiusKm * 8000))
        }
    }
}
