import Foundation

/// A throwaway hub CA certificate (public only, the key was deleted), made with openssl on the named curve P-256
/// with basicConstraints CA:TRUE, as the identity library requires of a hub CA.
enum HubCAFixture {
    static let pem = Data("""
        -----BEGIN CERTIFICATE-----
        MIIBODCB3qADAgECAgkAjobv1L3mTdowCgYIKoZIzj0EAwIwFjEUMBIGA1UEAwwL
        dGVzdCBodWIgQ0EwIBcNMjYxMjI5MTIwMzU3WhgPMjEyNjEyMDUxMjAzNTdaMBYx
        FDASBgNVBAMMC3Rlc3QgaHViIENBMFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAE
        faeE2JdIqLsJZ6SbzDYlSe1Mh0CQ7JOKJOqeK2RMUu1Wmb+8M//4557c/YfwfylD
        4EmIo2yNE4SPB6EG6+d/+aMTMBEwDwYDVR0TAQH/BAUwAwEB/zAKBggqhkjOPQQD
        AgNJADBGAiEAi6hga++qZyY5UbXFMQVXE3xl324UpG4+6I/bsO8msjMCIQD6b/eT
        pThKReKHkTIcNy6ZDWwQ+Lf3iV68K8fB8Hf6RQ==
        -----END CERTIFICATE-----

        """.utf8)
}
