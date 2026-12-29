import ThalmeshAppCore

/// A `MeshHostLink` with the `ScopeRuntime` under it, driven together.
struct LiveScopeMesh: ScopeMesh {
    let host: MeshHostLink
    let runtime: ScopeRuntime

    var link: any HostLink { host }

    var recovered: Bool { !runtime.recoveredFrom.isEmpty }

    func start() async {
        await runtime.start()
    }

    func suspend() async {
        await runtime.suspend()
    }

    func resume() async {
        await runtime.resume()
    }

    func stop() async {
        await host.stop()
        await runtime.stop()
    }
}
