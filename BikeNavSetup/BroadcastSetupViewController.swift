import UIKit
import ReplayKit

// Shown by iOS when you tap "Start Broadcast": asks for the IP of the bike screen
class BroadcastSetupViewController: UIViewController {
    private let field = UITextField()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.04, green: 0.04, blue: 0.05, alpha: 1)

        let title = UILabel()
        title.text = "Connect to bike screen"
        title.font = .systemFont(ofSize: 22, weight: .bold)
        title.textColor = .white
        title.textAlignment = .center

        let sub = UILabel()
        sub.text = "Type the IP shown on the bike screen"
        sub.font = .systemFont(ofSize: 14)
        sub.textColor = UIColor(white: 0.65, alpha: 1)
        sub.textAlignment = .center

        field.placeholder = "e.g. 172.20.10.5"
        field.text = UserDefaults.standard.string(forKey: "ip")
        field.keyboardType = .numbersAndPunctuation
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        field.borderStyle = .roundedRect
        field.font = .systemFont(ofSize: 20)
        field.textAlignment = .center

        let start = UIButton(type: .system)
        start.setTitle("Start", for: .normal)
        start.setTitleColor(.white, for: .normal)
        start.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
        start.backgroundColor = UIColor(red: 0.88, green: 0.05, blue: 0.12, alpha: 1)
        start.layer.cornerRadius = 14
        start.heightAnchor.constraint(equalToConstant: 50).isActive = true
        start.addTarget(self, action: #selector(startTapped), for: .touchUpInside)

        let cancel = UIButton(type: .system)
        cancel.setTitle("Cancel", for: .normal)
        cancel.setTitleColor(UIColor(white: 0.7, alpha: 1), for: .normal)
        cancel.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [title, sub, field, start, cancel])
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    @objc private func startTapped() {
        let ip = (field.text ?? "").trimmingCharacters(in: .whitespaces)
        guard !ip.isEmpty else { return }
        UserDefaults.standard.set(ip, forKey: "ip")
        let info: [String: NSCoding & NSObjectProtocol] = ["ip": ip as NSString]
        extensionContext?.completeRequest(withBroadcast: URL(string: "https://bikenav.local")!, setupInfo: info)
    }

    @objc private func cancelTapped() {
        let error = NSError(domain: "BikeNav", code: 0, userInfo: [NSLocalizedDescriptionKey: "Cancelled"])
        extensionContext?.cancelRequest(withError: error)
    }
}
