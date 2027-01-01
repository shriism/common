import CommonCore
import SwiftUI

struct ExploreView: View {
    @Environment(AppModel.self) private var model
    @State private var search = ""

    var body: some View {
        NavigationStack {
            Group {
                if search.isEmpty {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                            ForEach(model.subjects) { subject in
                                NavigationLink(value: subject) { tile(subject) }.buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                    }
                    .background(Color(.systemGroupedBackground))
                } else {
                    TopicList(subject: nil, search: search)
                }
            }
            .screenTitle("Explore")
            .navigationDestination(for: ContentStore.SubjectSummary.self) { SubjectView(subject: $0) }
            .navigationDestination(for: ContentStore.TopicSummary.self) { TopicView(topic: $0) }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search")
        }
    }

    private func tile(_ subject: ContentStore.SubjectSummary) -> some View {
        let style = SubjectStyle.of(subject.name)
        return VStack(alignment: .leading, spacing: 2) {
            Image(systemName: style.symbol).font(.title2).foregroundStyle(style.accent)
                .frame(height: 28).accessibilityHidden(true)
            Spacer(minLength: 16)
            Text(style.short).font(.headline)
            Text(subject.topicsReady == 0 ? "Soon" : subject.facts.formatted()).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(minHeight: 88)
        .panel()
        .accessibilityElement(children: .combine)
    }
}

struct SubjectView: View {
    @Environment(AppModel.self) private var model
    let subject: ContentStore.SubjectSummary
    @State private var search = ""

    var body: some View {
        let style = SubjectStyle.of(subject.name)
        TopicList(subject: subject.name, search: search)
            .screenTitle(style.short)
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search")
            .safeAreaInset(edge: .bottom) {
                if subject.facts > (model.mastery[subject.name]?.met ?? 0) {
                    Button("Learn") { model.play(subject: subject.name) }
                .buttonStyle(ActionStyle(.filled(style.fill))).padding(16)
                }
            }
    }
}

struct TopicList: View {
    @Environment(AppModel.self) private var model
    let subject: String?
    let search: String
    @State private var topics: [ContentStore.TopicSummary] = []

    var body: some View {
        List {
            let ready = topics.filter { $0.facts > 0 }, planned = topics.filter { $0.facts == 0 }
            if !ready.isEmpty {
                Section {
                    ForEach(ready) { topic in
                        NavigationLink(value: topic) {
                            Label {
                                LabeledContent(topic.title, value: topic.facts, format: .number)
                            } icon: {
                                let style = SubjectStyle.of(topic.subject)
                                Image(systemName: style.symbol).foregroundStyle(style.accent)
                            }
                        }
                    }
                }
            }
            if !planned.isEmpty {
                Section("Soon") {
                    ForEach(planned) { Text($0.title).foregroundStyle(.secondary) }
                }
            }
        }
        .overlay { if topics.isEmpty, !search.isEmpty { ContentUnavailableView.search(text: search) } }
        .task(id: search) {
            model.attempt { topics = try model.content.topics(subject: subject, matching: search.trimmingCharacters(in: .whitespaces)) }
        }
    }
}

struct TopicView: View {
    @Environment(AppModel.self) private var model
    let topic: ContentStore.TopicSummary
    @State private var facts: [(fact: Fact, memory: MemoryState?)] = []

    var body: some View {
        List {
            Section {
                ForEach(facts, id: \.fact.id) { item in
                    Label {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.fact.title)
                            // The fact itself stays hidden until it's met, so that the first card is a real test.
                            if let memory = item.memory {
                                Text(item.fact.statement).font(.subheadline).foregroundStyle(.secondary)
                                Text(memory.due.formatted(.relative(presentation: .named))).font(.caption).foregroundStyle(.tertiary)
                            }
                        }
                    } icon: {
                        Image(systemName: item.memory == nil ? "circle" : "checkmark.circle.fill")
                            .foregroundStyle(item.memory == nil ? Color(.tertiaryLabel) : SubjectStyle.of(topic.subject).accent)
                            .accessibilityLabel(item.memory == nil ? "New" : "Learned")
                    }
                }
            }
        }
        .screenTitle(topic.title)
        .toolbar {
            if let source = facts.first?.fact.source {
                ToolbarItem(placement: .topBarTrailing) {
                    Link(destination: source) { Image(.wikipedia) }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button("Practice") { model.play(topic: topic.title) }
                .buttonStyle(ActionStyle(.filled(SubjectStyle.of(topic.subject).fill))).padding(16)
        }
        .onAppear(perform: load)
        .onChange(of: model.session == nil) { load() }
    }

    private func load() {
        model.attempt {
            facts = try model.content.facts(topic: topic.title).map { ($0, try model.progress.memory(factID: $0.id)) }
        }
    }
}
