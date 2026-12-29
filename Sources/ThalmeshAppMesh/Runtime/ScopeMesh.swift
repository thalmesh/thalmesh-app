import ThalmeshAppCore

/// The mesh of one paired scope as the app drives it: the host link the screens show and the runtime under it.
/// `MeshLinks` holds one per scope and is the only caller, which keeps it testable without a network.
public protocol ScopeMesh: Sendable {
    /// The link to give to the app model.
    var link: any HostLink { get }
    /// Whether damaged local data was set aside when the mesh opened its stores.
    var recovered: Bool { get }
    /// Starts the runtime.
    func start() async
    /// For the app going to the background.
    func suspend() async
    /// For the app coming back.
    func resume() async
    /// Ends the link and the runtime for good.
    func stop() async
}
