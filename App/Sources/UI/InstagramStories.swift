import UIKit

/// Posts a picture straight to an Instagram story. Instagram only accepts this from apps registered with Meta,
/// so it needs Meowtown's Meta app ID; until that's set, the button doesn't show and Share (the share sheet,
/// which lists Instagram too) does the job.
enum InstagramStories {
    /// Meowtown's Meta (Facebook) app ID, from developers.facebook.com. Empty until Alvin registers the app.
    static let appID = ""

    @MainActor
    static var isAvailable: Bool {
        guard !appID.isEmpty, let url = URL(string: "instagram-stories://share") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    /// The picture centred on a cream background, the 9:16 shape stories use.
    static func storyImage(from picture: UIImage) -> UIImage {
        let size = CGSize(width: 1080, height: 1920)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor(red: 0xFD / 255, green: 0xF5 / 255, blue: 0xE8 / 255, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let width = size.width * 0.86
            let height = width * picture.size.height / max(1, picture.size.width)
            picture.draw(in: CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height))
        }
    }

    /// Opens Instagram with the picture as a story background. Returns false if Instagram couldn't be opened.
    @MainActor
    static func share(_ picture: UIImage) async -> Bool {
        guard isAvailable, let data = storyImage(from: picture).pngData(),
              let url = URL(string: "instagram-stories://share?source_application=\(appID)") else { return false }
        UIPasteboard.general.setItems([["com.instagram.sharedSticker.backgroundImage": data]],
                                      options: [.expirationDate: Date().addingTimeInterval(300)])
        return await UIApplication.shared.open(url)
    }
}
