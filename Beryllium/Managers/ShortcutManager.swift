// shortcut manager - builds a configuration profile (.mobileconfig) containing
// a web clip for a site. the web clip's url is beryllium://open?id=<uuid>, so
// tapping the home screen icon opens the site directly in beryllium.
//
// why a profile and not safari's "add to home screen": a safari web clip saves
// the page's url, which would be the temporary localhost server. that server
// is gone once beryllium is suspended, so the shortcut would break. safari also
// blocks navigating to self-contained data: urls. a profile web clip stores the
// custom-scheme url and the icon itself, so it works with no server afterwards.

import Foundation
import UIKit

struct ShortcutManager {
    static let profileContentType = "application/x-apple-aspen-config"

    /// generate the .mobileconfig data for a site's home screen shortcut.
    /// the payload identifiers are derived from the site id, so installing the
    /// profile again for the same site replaces the previous shortcut.
    static func generateProfile(for site: WebSite) -> Data? {
        let siteID = site.id.uuidString
        let name = site.name.isEmpty ? "beryllium" : site.name

        var webClip: [String: Any] = [
            "PayloadType": "com.apple.webClip.managed",
            "PayloadVersion": 1,
            "PayloadIdentifier": "com.beryllium.app.webclip.\(siteID)",
            "PayloadUUID": UUID().uuidString,
            "PayloadDisplayName": name,
            "Label": name,
            "URL": "beryllium://open?id=\(siteID)",
            "IsRemovable": true,
            "Precomposed": true,
        ]
        if let iconData = iconImage(for: site).pngData() {
            webClip["Icon"] = iconData
        }

        let profile: [String: Any] = [
            "PayloadType": "Configuration",
            "PayloadVersion": 1,
            "PayloadIdentifier": "com.beryllium.app.shortcut.\(siteID)",
            "PayloadUUID": UUID().uuidString,
            "PayloadDisplayName": "\(name) (beryllium shortcut)",
            "PayloadDescription": "adds a home screen icon that opens \(name) in beryllium.",
            "PayloadOrganization": "beryllium",
            "PayloadRemovalDisallowed": false,
            "PayloadContent": [webClip],
        ]

        return try? PropertyListSerialization.data(fromPropertyList: profile, format: .xml, options: 0)
    }

    /// square, unmasked icon (ios applies the rounded mask itself).
    /// mirrors SiteIconView: custom image if set, otherwise color + first letter.
    static func iconImage(for site: WebSite, side: CGFloat = 180) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let rect = CGRect(x: 0, y: 0, width: side, height: side)

        return UIGraphicsImageRenderer(size: rect.size, format: format).image { _ in
            if let image = site.iconSource.uiImage, image.size.width > 0, image.size.height > 0 {
                // aspect fill into the square
                let scale = max(side / image.size.width, side / image.size.height)
                let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                image.draw(in: CGRect(x: (side - size.width) / 2, y: (side - size.height) / 2,
                                      width: size.width, height: size.height))
                return
            }

            UIColor(hex: site.iconColorHex).setFill()
            UIRectFill(rect)

            let letter = String(site.name.prefix(1)).uppercased() as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: side * 0.45, weight: .bold),
                .foregroundColor: UIColor.white,
            ]
            let textSize = letter.size(withAttributes: attrs)
            letter.draw(at: CGPoint(x: (side - textSize.width) / 2, y: (side - textSize.height) / 2),
                        withAttributes: attrs)
        }
    }
}

private extension UIColor {
    // same parsing rules as Color(hex:), falling back to system blue
    convenience init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        guard hex.count == 6, Scanner(string: hex).scanHexInt64(&int) else {
            self.init(red: 0, green: 122 / 255, blue: 1, alpha: 1)
            return
        }
        self.init(red: CGFloat((int >> 16) & 0xFF) / 255,
                  green: CGFloat((int >> 8) & 0xFF) / 255,
                  blue: CGFloat(int & 0xFF) / 255,
                  alpha: 1)
    }
}
