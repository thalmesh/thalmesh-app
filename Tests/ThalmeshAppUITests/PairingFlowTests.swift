import Testing
@testable import ThalmeshAppUI

@MainActor
@Suite struct PairingFlowTests {
    private let service = DemoPairingService()

    private func flowAtCode() async -> PairingFlow {
        let flow = PairingFlow(service: service)
        await flow.begin(scope: "home", node: "phone")
        await flow.paste(challenge: DemoPairingService.challenge)
        return flow
    }

    @Test func happyPathEndsPairedAndListed() async throws {
        let flow = PairingFlow(service: service)
        await flow.begin(scope: " home\n", node: "phone")
        #expect(flow.step == .commitment(scope: "home", text: "demo-commitment-home-phone"))
        await flow.paste(challenge: "  \(DemoPairingService.challenge)\n")
        #expect(flow.step == .code(scope: "home", request: "demo-request-home", code: DemoPairingService.code))
        await flow.paste(bundle: DemoPairingService.bundle)
        let host = PairedHostItem(scope: "home", address: "hub.example.net:443")
        #expect(flow.step == .done(host))
        #expect(flow.error == nil)
        #expect(await service.pairedHosts() == [host])
    }

    @Test func aRefusedStepStaysWithItsSentence() async {
        let flow = PairingFlow(service: service)
        await flow.begin(scope: "Home!", node: "phone")
        #expect(flow.step == .names)
        #expect(flow.error == DemoPairingError.badName.errorDescription)

        await flow.begin(scope: "home", node: "phone")
        #expect(flow.error == nil)
        await flow.paste(challenge: "nonsense")
        #expect(flow.step == .commitment(scope: "home", text: "demo-commitment-home-phone"))
        #expect(flow.error == DemoPairingError.badChallenge.errorDescription)

        await flow.paste(challenge: DemoPairingService.challenge)
        await flow.paste(bundle: "nonsense")
        #expect(flow.step == .code(scope: "home", request: "demo-request-home", code: DemoPairingService.code))
        #expect(flow.error == DemoPairingError.badBundle.errorDescription)
    }

    @Test func cancelGoesBackToTheStartAndLeavesNothingPending() async {
        let flow = await flowAtCode()
        await flow.cancel()
        #expect(flow.step == .names)
        #expect(await service.pending() == nil)
        #expect(await service.pairedHosts().isEmpty)
    }

    @Test func resumesAtTheCommitment() async {
        let first = PairingFlow(service: service)
        await first.begin(scope: "home", node: "phone")
        let again = PairingFlow(service: service)
        await again.resume()
        #expect(again.step == first.step)
    }

    @Test func resumesAtTheCode() async {
        let first = await flowAtCode()
        let again = PairingFlow(service: service)
        await again.resume()
        #expect(again.step == first.step)
        await again.paste(bundle: DemoPairingService.bundle)
        #expect(again.step == .done(PairedHostItem(scope: "home", address: "hub.example.net:443")))
    }

    @Test func resumeWithoutAPairingStaysAtTheStart() async {
        let flow = PairingFlow(service: service)
        await flow.resume()
        #expect(flow.step == .names)
        #expect(flow.error == nil)
    }

    @Test func stepsOutOfOrderAreIgnored() async {
        let flow = PairingFlow(service: service)
        await flow.paste(challenge: DemoPairingService.challenge)
        await flow.paste(bundle: DemoPairingService.bundle)
        #expect(flow.step == .names)
    }

    @Test func nodeIDFromTheDeviceName() {
        #expect(PairingFlow.nodeID(fromDeviceName: "Robin's iPhone 17") == "robin-s-iphone-17")
        #expect(PairingFlow.nodeID(fromDeviceName: "  MacBook--Pro ") == "macbook-pro")
        #expect(PairingFlow.nodeID(fromDeviceName: "Ünïcode") == "n-code")
        #expect(PairingFlow.nodeID(fromDeviceName: "!!!") == "device")
    }

    @Test func theCodeIsShownInTwoGroups() {
        #expect(PairingCodeStep.grouped("123456") == "123 456")
        #expect(PairingCodeStep.grouped("12345") == "12345")
    }

    @Test func theFirstRunTextNamesWhereTheKeyStays() {
        #expect(FirstRunView.text(isHardwareBacked: true).hasSuffix("keeps it in the Secure Enclave."))
        #expect(FirstRunView.text(isHardwareBacked: false).hasSuffix("keeps it in this device's keychain."))
    }
}
