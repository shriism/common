import SwiftUI

@main
struct CommonApp: App {
    @State private var launch = Result { try AppModel.live() }

    var body: some Scene {
        WindowGroup {
            switch launch {
            case .success(let model): RootView().environment(model)
            case .failure(let error):
                ContentUnavailableView {
                    Label("Common couldn't open its library", systemImage: "books.vertical")
                } description: {
                    Text(error.localizedDescription)
                } actions: {
                    Button("Try again") { launch = Result { try AppModel.live() } }
                }
            }
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var model = model
        TabView {
            Tab("Today", systemImage: "sun.max") { TodayView() }
            Tab("Explore", systemImage: "square.grid.2x2") { ExploreView() }
            Tab("Progress", systemImage: "chart.bar") { ProgressTab() }
        }
        .fullScreenCover(item: $model.session, onDismiss: model.refresh) { SessionView(session: $0) }
        .alert("Something went wrong", isPresented: .constant(model.problem != nil)) {
            Button("OK") { model.problem = nil }
        } message: { Text(model.problem ?? "") }
        .onChange(of: scenePhase) { _, phase in if phase == .active { model.refresh() } }
    }
}
