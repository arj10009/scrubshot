import UIKit

/// A made-up message. The name, number and address are fictional; the phone
/// number is one Australia reserves for fiction.
enum Sample {
    static let message = """
    Hi doctor, new booking for tonight.
    Patient: Jane Citizen
    DOB 01/02/1953
    Medicare 2123 45670 1
    Fever and cough for 2 days, more short of breath this evening.
    Lives alone at 12 Example Street, Perth WA 6000
    Call her daughter Sarah Citizen on 0491 570 006 when you arrive.
    """

    static func screenshot() -> UIImage {
        let size = CGSize(width: 1170, height: 1240)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            let title = NSAttributedString(string: "Reception", attributes: [
                .font: UIFont.systemFont(ofSize: 52, weight: .semibold), .foregroundColor: UIColor.black,
            ])
            title.draw(at: CGPoint(x: (size.width - title.size().width) / 2, y: 70))

            let bubble = CGRect(x: 50, y: 190, width: 960, height: 960)
            UIColor(white: 0.91, alpha: 1).setFill()
            UIBezierPath(roundedRect: bubble, cornerRadius: 56).fill()

            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 12
            paragraph.paragraphSpacing = 18
            NSAttributedString(string: message, attributes: [
                .font: UIFont.systemFont(ofSize: 50), .foregroundColor: UIColor.black, .paragraphStyle: paragraph,
            ]).draw(in: bubble.insetBy(dx: 48, dy: 44))
        }
    }
}
