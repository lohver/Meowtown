import Foundation

/// Branded invite links. iCloud makes the real invite (https://www.icloud.com/share/<code>#<title>); players share
/// https://meowtown.app/join#<code> instead. The code sits after the #, which browsers never send to the website,
/// and the join page forwards it straight to iCloud, which opens Meowtown to accept.
public enum InviteLink {
    public static let host = "meowtown.app"

    /// The branded link for an iCloud share link, or nil if it isn't one.
    public static func branded(from iCloud: URL) -> URL? {
        guard let code = code(fromICloud: iCloud) else { return nil }
        return URL(string: "https://\(host)/join#\(code)")
    }

    /// The iCloud share link a branded link stands for, or nil if it isn't one.
    public static func iCloud(from branded: URL) -> URL? {
        guard branded.host?.lowercased() == host || branded.host?.lowercased() == "www.\(host)",
              branded.path == "/join" || branded.path == "/join.html",
              let code = branded.fragment, isValid(code) else { return nil }
        return URL(string: "https://www.icloud.com/share/\(code)")
    }

    static func code(fromICloud url: URL) -> String? {
        guard let host = url.host?.lowercased(), host == "www.icloud.com" || host == "icloud.com" else { return nil }
        let parts = url.path.split(separator: "/")
        guard parts.count == 2, parts[0] == "share", isValid(String(parts[1])) else { return nil }
        return String(parts[1])
    }

    /// Letters, digits, - and _, as iCloud share codes are. The join page checks the same.
    static func isValid(_ code: String) -> Bool {
        (6...120).contains(code.count) && code.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }
}
