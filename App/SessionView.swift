import CommonCore
import SwiftUI

struct SessionView: View {
    let session: Session

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()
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

    private func header(_ card: QuizCard) -> some View {
        let style = SubjectStyle.of(card.fact.subject)
        return VStack(alignment: .leading, spacing: 14) {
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
                Text(session.isRetry ? "Retry" : card.isNew ? "New" : "").foregroundStyle(.secondary)
            }
            .font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 20)
    }
}

struct QuestionView: View {
    let card: QuizCard
    let session: Session

    private var tint: Color { SubjectStyle.of(card.fact.subject).fill }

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
            .font(.title2.bold())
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
            Label(verdict.skipped ? "Answer" : heading, systemImage: verdict.skipped ? "lightbulb.fill" : symbol)
                .font(.headline)
                .foregroundStyle(verdict.skipped ? Color.primary : verdict.outcome == .missed ? .red : verdict.outcome == .shaky ? .orange : .green)
                .accessibilityIdentifier("verdict")
            if verdict.outcome == .missed, let given = verdict.given {
                Text("You: \(given)").font(.subheadline).foregroundStyle(.secondary)
            }
            Text(card.fact.statement).font(.body.weight(.medium)).fixedSize(horizontal: false, vertical: true)
            Text(card.fact.detail).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let source = card.fact.source {
                Link(destination: source) { Label("Wikipedia", systemImage: "arrow.up.right") }
                    .font(.subheadline)
            }
            buttons.padding(.top, 4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(topLeadingRadius: 28, topTrailingRadius: 28))
        .background(alignment: .bottom) { Color(.secondarySystemGroupedBackground).frame(height: 60).offset(y: 50) }
    }

    @ViewBuilder private var buttons: some View {
        if isChoice, verdict.outcome.isCorrect, !session.isRetry {
            HStack {
                button("Guessed", .shaky, prominent: false)
                button("Knew it", card.isNew ? .instant : .knew)
            }
        } else if isTyped, verdict.outcome == .missed, verdict.given != nil {
            HStack {
                button("I was right", .knew, prominent: false)
                button("Next", nil)
            }
        } else {
            button("Next", nil)
        }
    }

    @ViewBuilder private func button(_ title: String, _ outcome: Outcome?, prominent: Bool = true) -> some View {
        Button(title) { session.advance(as: outcome) }
            .buttonStyle(ActionStyle(prominent ? .filled(SubjectStyle.of(card.fact.subject).fill) : .plain))
            .accessibilityIdentifier(prominent ? "advance" : "alternative")
    }

    private var heading: String {
        switch verdict.outcome {
        case .missed: "Incorrect"
        case .shaky: "Almost"
        default: "Correct"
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
                VStack(spacing: 4) {
                    Text("\(remembered)/\(session.results.count)")
                        .font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
                        .accessibilityLabel("\(remembered) of \(session.results.count) correct")
                        .accessibilityIdentifier("score")
                    Text("Correct").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                section("Missed", session.results.filter { !$0.outcome.isCorrect })
                section("Shaky", session.results.filter { $0.outcome == .shaky })
                section("Known", session.results.filter { $0.outcome == .knew || $0.outcome == .instant })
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

    @ViewBuilder
    private func section(_ title: String, _ items: [(fact: Fact, outcome: Outcome, wasNew: Bool)]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.headline)
                ForEach(items, id: \.fact.id) { item in
                    let style = SubjectStyle.of(item.fact.subject)
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: style.symbol).foregroundStyle(style.accent).frame(width: 24)
                            .accessibilityHidden(true)
                        Text(item.fact.statement).font(.subheadline)
                    }
                }
            }
            .panel()
        }
    }
}
