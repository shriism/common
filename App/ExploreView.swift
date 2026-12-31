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
            .navigationTitle("Explore")
            .navigationDestination(for: ContentStore.SubjectSummary.self) { SubjectView(subject: $0) }
            .navigationDestination(for: ContentStore.TopicSummary.self) { TopicView(topic: $0) }
            .searchable(text: $search, prompt: "Search all topics")
        }
    }

    private func tile(_ subject: ContentStore.SubjectSummary) -> some View {
        let style = SubjectStyle.of(subject.name)
        return VStack(alignment: .leading, spacing: 4) {
            Image(systemName: style.symbol).font(.title2).accessibilityHidden(true)
            Spacer(minLength: 20)
            Text(style.short).font(.headline)
            Text(subject.topicsReady == 0 ? "Coming soon" : "\(subject.facts) facts").font(.subheadline).opacity(0.9)
        }
        .foregroundStyle(.white)
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 130, alignment: .leading)
        .background(style.color, in: .rect(cornerRadius: 22))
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
            .navigationTitle(style.short)
            .searchable(text: $search, prompt: "Search \(style.short)")
            .safeAreaInset(edge: .bottom) {
                if subject.facts > (model.mastery[subject.name]?.met ?? 0) {
                    Button { model.play(subject: subject.name) } label: {
                        Text("Learn something new").font(.headline).frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.borderedProminent).tint(style.color).padding(16)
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
                Section("Ready to learn") {
                    ForEach(ready) { topic in
                        NavigationLink(value: topic) {
                            Label {
                                VStack(alignment: .leading) {
                                    Text(topic.title)
                                    Text("\(topic.facts) facts").font(.subheadline).foregroundStyle(.secondary)
                                }
                            } icon: {
                                let style = SubjectStyle.of(topic.subject)
                                Image(systemName: style.symbol).foregroundStyle(style.color)
                            }
                        }
                    }
                }
            }
            if !planned.isEmpty {
                Section("Coming later") {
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
                    VStack(alignment: .leading, spacing: 6) {
                        // Unmet facts stay hidden so that the first question is a real test.
                        if let memory = item.memory {
                            Text(item.fact.statement)
                            Text("Next review \(memory.due.formatted(.relative(presentation: .named)))")
                                .font(.subheadline).foregroundStyle(.secondary)
                        } else {
                            Label("Not met yet", systemImage: "questionmark.circle").foregroundStyle(.secondary)
                        }
                    }
                }
            } footer: {
                if let source = facts.first?.fact.source { Link("Source: Wikipedia", destination: source) }
            }
        }
        .navigationTitle(topic.title)
        .safeAreaInset(edge: .bottom) {
            Button { model.play(topic: topic.title) } label: {
                Text("Practice this topic").font(.headline).frame(maxWidth: .infinity, minHeight: 40)
            }
            .buttonStyle(.borderedProminent).tint(SubjectStyle.of(topic.subject).color).padding(16)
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
