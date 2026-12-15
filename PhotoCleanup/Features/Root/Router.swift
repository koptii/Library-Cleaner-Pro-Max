import Observation

enum Route: Hashable {
    case library
    case mode(CleanupMode)
    case around(AssetID)
    case apply
    case scan
    case settings
}

@Observable
final class Router {
    var path: [Route] = []

    func openApply() {
        if path.last != .apply { path.append(.apply) }
    }

    func popToRoot() {
        path.removeAll()
    }
}
