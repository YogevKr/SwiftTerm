#if !SWIFTTERM_EMBEDDED
// Checked-in replacement for the SwiftTermBuildInfoPlugin output: the
// build-tool plugin breaks multi-arch `swift build --arch arm64 --arch x86_64`
// (xcbuild cannot resolve the plugin target). Values describe the upstream
// base of the rai-v2 branch; bump `commit` when rebasing onto a new upstream.

/// Source-control information for this SwiftTerm build.
public enum SwiftTermBuildInfo {
    /// The Git branch, if the build uses a branch checkout.
    public static let branch: String? = "rai-v2"

    /// The exact Git tag for the current commit, if one is available.
    public static let tag: String? = nil

    /// The full Git commit identifier of the upstream base, if one is available.
    public static let commit: String? = "233c6ba11aa9b2b9ffbd6b90467b079402f3c264"

    /// Whether the repository had uncommitted changes during the build.
    public static let hasUncommittedChanges: Bool? = nil

    /// A value suitable for display in logs and diagnostic output.
    public static let version: String = {
        let base = tag ?? commit.map { String($0.prefix(12)) } ?? "unknown"
        return hasUncommittedChanges == true ? "\(base)-modified" : base
    }()
}

#endif
