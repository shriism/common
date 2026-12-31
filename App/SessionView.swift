import CommonCore
import SwiftUI

struct SessionView: View {
    let session: Session

    var body: some View {
        ZStack {
            background.ignoresSafeArea()
            if let card = session.card {
                VStack(spacing: 0) {
                    header(card)
                    QuestionView(card: card, session: session).id(session.index)
                }
                .transition(.opacity)
            } else {
                SummaryView(session: session)
            }
        }
        .animation(.snappy(duration: 0.3), value: session.index)
        .sensoryFeedback(trigger: session.verdict) { _, new in
            new.map { $0.outcome == .missed ? .error : .success }
        }
    }

    private var background: Color {
        session.card.map { SubjectStyle.of($0.fact.subject).color } ?? Color(.systemGroupedBackground)
    }

    private func header(_ card: QuizCard) -> some View {
        let style = SubjectStyle.of(card.fact.subject)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Button { session.close() } label: {
                    Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44).contentShape(.rect)
                }
                .accessibilityLabel("End round")
                ProgressView(value: session.fraction).tint(.white)
                    .accessibilityLabel("Round progress")
            }
            HStack {
                Label(style.short, systemImage: style.symbol)
                Spacer()
                if session.isRetry { Text("Try again") } else if card.isNew { Text("New") }
            }
            .font(.subheadline.weight(.semibold))
            .opacity(0.9)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
    }
}

struct QuestionView: View {
    let card: QuizCard
    let session: Session

    private var tint: Color { SubjectStyle.of(card.fact.subject).color }

    var body: some View {
        Group {
            if case .map(let latitude, let longitude, let radius) = card.question.format {
                VStack(alignment: .leading, spacing: 14) {
                    prompt.padding(.horizontal, 20)
                    MapAnswer(latitude: latitude, longitude: longitude, radiusKm: radius, tint: tint, session: session)
                }
                .padding(.top, 18)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        prompt
                        answerArea
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let verdict = session.verdict {
                FeedbackPanel(card: card, verdict: verdict, session: session)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.3), value: session.verdict)
    }

    private var prompt: some View {
        Text(card.question.prompt)
            .font(.title.bold())
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("prompt")
    }

    @ViewBuilder private var answerArea: some View {
        switch card.question.format {
        case .choice(let answer, let wrong): ChoiceAnswer(answer: answer, wrong: wrong, tint: tint, session: session)
        case .type(let accepted): TypedAnswer(accepted: accepted, tint: tint, session: session)
        case .list(let items): ListAnswer(items: items, tint: tint, session: session)
        case .order(let items): OrderAnswer(items: items, tint: tint, session: session)
        case .number(let value, let tolerance, let unit):
            NumberAnswer(value: value, tolerance: tolerance, unit: unit, tint: tint, session: session)
        case .sort(let groups): SortAnswer(groups: groups, tint: tint, session: session)
        case .recall(let answer): RecallAnswer(answer: answer, tint: tint, session: session)
        case .map: EmptyView()
        }
    }
}

struct FeedbackPanel: View {
    let card: QuizCard
    let verdict: Session.Verdict
    let session: Session

    private var isTyped: Bool { if case .type = card.question.format { true } else { false } }
    private var isChoice: Bool { card.question.format.demand == 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(verdict.skipped ? "Here's the answer" : heading, systemImage: verdict.skipped ? "lightbulb.fill" : symbol)
                .font(.headline)
                .foregroundStyle(verdict.skipped ? Color.primary : verdict.outcome == .missed ? .red : verdict.outcome == .shaky ? .orange : .green)
                .accessibilityIdentifier("verdict")
            if verdict.outcome == .missed, let given = verdict.given {
                Text("You said: \(given)").font(.subheadline).foregroundStyle(.secondary)
            }
            Text(card.fact.statement).font(.body.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            Text(card.fact.detail).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let source = card.fact.source {
                Link(destination: source) { Label("Read more on Wikipedia", systemImage: "arrow.up.right") }
                    .font(.subheadline)
            }
            buttons.padding(.top, 4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground), in: .rect(topLeadingRadius: 28, topTrailingRadius: 28))
        .background(alignment: .bottom) { Color(.systemBackground).frame(height: 60).offset(y: 50) }
    }

    @ViewBuilder private var buttons: some View {
        if isChoice, verdict.outcome.isCorrect, !session.isRetry {
            HStack {
                button("I guessed", .shaky, prominent: false)
                button("I knew it", card.isNew ? .instant : .knew)
            }
        } else if isTyped, verdict.outcome == .missed, verdict.given != nil {
            HStack {
                button("I was right", .knew, prominent: false)
                button("Continue", nil)
            }
        } else {
            button("Continue", nil)
        }
    }

    @ViewBuilder private func button(_ title: String, _ outcome: Outcome?, prominent: Bool = true) -> some View {
        let action = Button { session.advance(as: outcome) } label: {
            Text(title).font(.headline).frame(maxWidth: .infinity, minHeight: 36)
        }
        .accessibilityIdentifier(prominent ? "advance" : "alternative")
        if prominent {
            action.buttonStyle(.borderedProminent).tint(SubjectStyle.of(card.fact.subject).color)
        } else {
            action.buttonStyle(.bordered).tint(.primary)
        }
    }

    private var heading: String {
        switch verdict.outcome {
        case .missed: "Not quite"
        case .shaky: "Nearly there"
        default: "That's right"
        }
    }

    private var symbol: String {
        switch verdict.outcome {
        case .missed: "xmark.circle.fill"
        case .shaky: "circle.lefthalf.filled"
        default: "checkmark.circle.fill"
        }
    }
}

struct SummaryView: View {
    let session: Session

    private var remembered: Int { session.results.filter { $0.outcome.isCorrect }.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Round done").font(.largeTitle.bold())
                    Text("You got \(remembered) of \(session.results.count) on the first try.")
                        .font(.title3).foregroundStyle(.secondary)
                }
                section("Coming back soon", session.results.filter { !$0.outcome.isCorrect })
                section("New to you", session.results.filter { $0.wasNew && $0.outcome == .shaky })
                section("You know these", session.results.filter { $0.outcome == .knew || $0.outcome == .instant })
                section("Still settling in", session.results.filter { !$0.wasNew && $0.outcome == .shaky })
            }
            .padding(20)
            .padding(.top, 24)
        }
        .safeAreaInset(edge: .bottom) {
            Button { session.close() } label: { Text("Done").font(.headline).frame(maxWidth: .infinity, minHeight: 40) }
                .buttonStyle(.borderedProminent)
                .tint(.brand)
                .padding(20)
                .accessibilityIdentifier("finishRound")
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [(fact: Fact, outcome: Outcome, wasNew: Bool)]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.headline)
                ForEach(items, id: \.fact.id) { item in
                    let style = SubjectStyle.of(item.fact.subject)
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: style.symbol).foregroundStyle(style.color).frame(width: 24)
                            .accessibilityHidden(true)
                        Text(item.fact.statement).font(.subheadline)
                    }
                }
            }
            .panel()
        }
    }
}
