import Testing

/// Parent suite that serializes all tests using MockURLProtocol.
/// MockURLProtocol uses shared static state (requestHandler, lastRequest),
/// so suites that depend on it must not run concurrently.
@Suite(.serialized)
struct AllNetworkTests {}
