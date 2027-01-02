import CommonCore
import MapKit
import SwiftUI

struct SessionView: View {
    let session: Session

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()
            if let current = session.current {
                VStack(spacing: 16) {
                    header(current)
                    CardView(study: current, session: session).id(session.index)
                        .transition(.asymmetric(insertion: .scale(scale: 0.94).combined(with: .opacity), removal: .opacity))
                }
                .padding(.bottom, 12)
            } else {
                SummaryView(session: session)
            }
        }
        .animation(.snappy(duration: 0.3), value: session.index)
        .sensoryFeedback(.impact(weight: .light), trigger: session.isFlipped)
    }

    private func header(_ current: StudyCard) -> some View {
        let style = SubjectStyle.of(current.fact.subject)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                Button { session.close() } label: {
                    Image(systemName: "xmark").font(.headline).foregroundStyle(.secondary)
                        .frame(width: 44, height: 44, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("End round")
                ProgressView(value: session.fraction).tint(style.accent)
                    .accessibilityLabel("Round progress")
            }
            HStack {
                Label(style.short, systemImage: style.symbol).foregroundStyle(style.accent)
                Spacer()
                Text(session.isRetry ? "Retry" : current.isNew ? "New" : "").foregroundStyle(.secondary)
            }
            .font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 20)
    }
}

/// One flashcard. Tap to flip it either way, then rate it with the buttons or swipe: right for Good, left for Again.
private struct CardView: View {
    let study: StudyCard
    let session: Session
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drag: CGFloat = 0

    private static let swipeDistance: CGFloat = 110

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                face(isBack: false)
                face(isBack: true)
            }
            .overlay { swipeHint }
            .offset(x: drag)
            .rotationEffect(.degrees(reduceMotion ? 0 : drag / 28), anchor: .bottom)
            .onTapGesture { session.flip() }
            .gesture(swipe, isEnabled: session.isRevealed)
            .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.45), value: session.isFlipped)
            controls
        }
        .padding(.horizontal, 20)
    }

    private func face(isBack: Bool) -> some View {
        let isShowing = session.isFlipped == isBack
        return Group { if isBack { back } else { front } }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 28, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 16, y: 6)
            .rotation3DEffect(.degrees(reduceMotion || isShowing ? 0 : isBack ? -180 : 180), axis: (0, 1, 0), perspective: 0.4)
            .opacity(isShowing ? 1 : 0)
            .accessibilityHidden(!isShowing)
            .allowsHitTesting(isShowing)
    }

    private var front: some View {
        VStack(spacing: 0) {
            if let place = study.card.place { PlaceMap(place: place) }
            CenteredScroll {
                Text(study.card.front)
                    .font(.title2.bold()).multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("front")
            }
            .frame(maxHeight: study.card.place == nil ? .infinity : 130)
        }
    }

    private var back: some View {
        CenteredScroll {
            VStack(spacing: 20) {
                Text(study.card.front).font(.subheadline).foregroundStyle(.secondary)
                Text(study.card.back)
                    .font(study.card.back.count > 60 ? .title3.weight(.semibold) : .title.bold())
                    .accessibilityIdentifier("back")
                Text(study.fact.detail).font(.callout).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(.vertical, 28)
        }
        .overlay(alignment: .topTrailing) {
            if let source = study.fact.source {
                Link(destination: source) { Image(.wikipedia).frame(width: 44, height: 44).contentShape(.rect) }
                    .foregroundStyle(.secondary).padding(8)
            }
        }
    }

    @ViewBuilder private var controls: some View {
        if !session.isRevealed {
            Button("Flip") { session.flip() }
                .buttonStyle(ActionStyle(.filled(SubjectStyle.of(study.fact.subject).fill)))
                .frame(height: 64)
                .accessibilityIdentifier("flip")
        } else {
            HStack(spacing: 8) {
                // A repeat is only practice, so it's either recalled or not.
                ForEach(session.isRetry ? [.missed, .knew] : Outcome.allCases, id: \.self) { outcome in
                    Button { session.rate(outcome) } label: {
                        VStack(spacing: 2) {
                            Text(outcome.title).font(.subheadline.weight(.semibold)).foregroundStyle(outcome.color)
                            if let wait = wait(outcome) {
                                Text(wait).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                            }
                        }
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(outcome.rawValue)
                }
            }
        }
    }

    /// How long until the card returns. A missed card also returns this round.
    private func wait(_ outcome: Outcome) -> String? {
        if outcome == .missed { return "Soon" }
        guard let due = session.options[outcome]?.due else { return nil }
        let days = max(1, Int((due.timeIntervalSinceNow / 86_400).rounded()))
        return days < 30 ? "\(days)d" : days < 365 ? "\(Int((Double(days) / 30.4).rounded()))mo" : String(format: "%.1fy", Double(days) / 365)
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { value in
                // Mostly vertical drags belong to scrolling.
                if drag != 0 || abs(value.translation.width) > abs(value.translation.height) { drag = value.translation.width }
            }
            .onEnded { _ in
                let distance = drag
                if abs(distance) > Self.swipeDistance {
                    withAnimation(.easeOut(duration: 0.2)) { drag = distance > 0 ? 600 : -600 } completion: {
                        session.rate(distance > 0 ? .knew : .missed)
                    }
                } else {
                    withAnimation(.snappy) { drag = 0 }
                }
            }
    }

    @ViewBuilder private var swipeHint: some View {
        if drag != 0 {
            let outcome: Outcome = drag > 0 ? .knew : .missed
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(outcome.color, lineWidth: 4)
                .overlay(alignment: .top) { Text(outcome.title).font(.headline).foregroundStyle(outcome.color).padding(20) }
                .opacity(min(1, abs(drag) / Self.swipeDistance))
                .allowsHitTesting(false)
        }
    }
}

extension Outcome {
    var title: String {
        switch self {
        case .missed: "Again"
        case .shaky: "Hard"
        case .knew: "Good"
        case .instant: "Easy"
        }
    }

    var color: Color {
        switch self {
        case .missed: .red
        case .shaky: .orange
        case .knew: .green
        case .instant: .blue
        }
    }
}

/// Centres short text, and scrolls when it's too tall to fit.
private struct CenteredScroll<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                content.padding(24).frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

/// Satellite imagery carries no place names, so it can't give the answer away.
private struct PlaceMap: View {
    let place: Flashcard.Place

    var body: some View {
        let center = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
        let span = min(max(place.radiusKm * 7, 1500), 9000) * 1000
        Map(initialPosition: .region(MKCoordinateRegion(center: center, latitudinalMeters: span, longitudinalMeters: span)), interactionModes: []) {
            Annotation("", coordinate: center) {
                Image(systemName: "mappin.circle.fill").font(.largeTitle).foregroundStyle(.white, .red).shadow(radius: 3)
            }
        }
        .mapStyle(.imagery(elevation: .flat))
        .allowsHitTesting(false)
        .accessibilityLabel("Map")
    }
}

struct SummaryView: View {
    let session: Session

    private var remembered: Int { session.results.filter { $0.outcome.isCorrect }.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(spacing: 4) {
                    Text("\(remembered)/\(session.results.count)")
                        .font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
                        .accessibilityLabel("\(remembered) of \(session.results.count) remembered")
                        .accessibilityIdentifier("score")
                    Text("Remembered").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                ForEach(Outcome.allCases, id: \.self) { outcome in
                    section(outcome.title, session.results.filter { $0.outcome == outcome }.map(\.fact))
                }
            }
            .padding(20)
            .padding(.top, 24)
        }
        .safeAreaInset(edge: .bottom) {
            Button("Done") { session.close() }
                .buttonStyle(ActionStyle(.filled(.brand)))
                .padding(20)
                .accessibilityIdentifier("finishRound")
        }
    }

    @ViewBuilder private func section(_ title: String, _ facts: [Fact]) -> some View {
        if !facts.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.headline)
                ForEach(facts) { fact in
                    let style = SubjectStyle.of(fact.subject)
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: style.symbol).foregroundStyle(style.accent).frame(width: 24)
                            .accessibilityHidden(true)
                        Text(fact.statement).font(.subheadline)
                    }
                }
            }
            .panel()
        }
    }
}
