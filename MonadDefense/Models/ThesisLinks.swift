import Foundation

/// Deep links between the course and the thesis reader (2026-11-30).
///
/// The shared key is the thesis's own LaTeX `\label` (`fig:est:model`,
/// `eq:sp:share`): the guide notes name items by it, the compiler ships it as a
/// step's `refs`, and the reader resolves it from the `.aux` of the PDF build.
///
/// - App to reader: `https://monad.dubec.dev/thesis/#<label>`, an RFC 3986
///   fragment. A step without a label but with an argument-chain anchor links
///   to `#arg:<chapter>.<slug>`. The grammar is
///   `monad_knowledge/reader/frontend/app/deeplink.mjs` in the research repo.
/// - Reader to app: the universal link `https://desk.monad.dubec.dev/guide/<label>`.
///   It sits on the Desk host because iOS does not hand a link to an app when
///   the page that holds it is on the same domain, and the reader is on
///   monad.dubec.dev. Without the app the Desk API redirects to the reader.
enum ThesisLinks {
    static let reader = URL(string: "https://monad.dubec.dev/thesis/")!
    static let universalHost = "desk.monad.dubec.dev"
    static let universalPrefix = "/guide/"

    /// What a fragment may keep readable (RFC 3986 allows `:` `/` `@` there).
    private static let fragmentAllowed: CharacterSet = {
        var set = CharacterSet.alphanumerics
        set.insert(charactersIn: "-._~:/@")
        return set
    }()

    /// The reader at one fragment target: a `\label` or `arg:<link>`.
    static func reader(target: String) -> URL? {
        guard let encoded = target.addingPercentEncoding(withAllowedCharacters: fragmentAllowed) else { return nil }
        return URL(string: reader.absoluteString + "#" + encoded)
    }

    /// The reader link of a step: its first thesis label, else its first
    /// argument-chain link (`<chapter>.<slug>`; a hypothesis slug has no dot
    /// and no anchor in the text).
    static func reader(for step: GuideStep) -> URL? {
        if let label = step.refs?.first { return reader(target: label) }
        if let link = step.anchors.first(where: { $0.contains(".") }) { return reader(target: "arg:\(link)") }
        return nil
    }

    /// The `\label` a universal link names, or nil for any other URL.
    static func label(from url: URL) -> String? {
        guard url.scheme == "https", url.host() == universalHost, url.path().hasPrefix(universalPrefix) else { return nil }
        let label = String(url.path(percentEncoded: false).dropFirst(universalPrefix.count))
        return label.isEmpty ? nil : label
    }
}
