import AppKit

/// What the overlay header shows for the current permission state and target.
struct HeaderContent {
    let icon: NSImage?
    let title: String
    let subtitle: String
    /// Runs when the header is clicked. The overlay closes afterwards.
    let action: (() -> Void)?

    static func make(isTrusted: Bool, target: TargetWindow?) -> HeaderContent {
        guard isTrusted else {
            return HeaderContent(
                icon: NSApp.applicationIconImage,
                title: "Abra needs Accessibility access",
                subtitle: "Click to open System Settings",
                action: Permissions.openAccessibilitySettings
            )
        }
        guard let target else {
            return HeaderContent(icon: nil, title: "No window", subtitle: "", action: nil)
        }
        return HeaderContent(
            icon: target.app.icon,
            title: target.app.localizedName ?? "",
            subtitle: target.window == nil ? "No window" : target.title,
            action: nil
        )
    }
}

/// The overlay's top row: icon, title and subtitle, and a ✕ button.
final class HeaderView: NSView {
    private static let iconSize: CGFloat = 34
    private static let closeSize: CGFloat = 24
    private static let spacing: CGFloat = 10

    private let action: (() -> Void)?
    private let onClose: () -> Void
    private let closeButton = CloseButton()

    init(frame: NSRect, content: HeaderContent, onClose: @escaping () -> Void) {
        action = content.action
        self.onClose = onClose
        super.init(frame: frame)

        if let icon = content.icon {
            let iconView = NSImageView(image: icon)
            iconView.imageScaling = .scaleProportionallyUpOrDown
            iconView.frame = NSRect(x: 0, y: (bounds.height - Self.iconSize) / 2, width: Self.iconSize, height: Self.iconSize)
            addSubview(iconView)
        }

        closeButton.frame = NSRect(
            x: bounds.width - Self.closeSize,
            y: (bounds.height - Self.closeSize) / 2,
            width: Self.closeSize,
            height: Self.closeSize
        )
        closeButton.target = self
        closeButton.action = #selector(closeClicked)
        addSubview(closeButton)

        let title = Self.label(content.title, font: .systemFont(ofSize: 14, weight: .semibold), color: Theme.text)
        // Only the clickable header (no Accessibility access) has an action, and its subtitle says what a click does.
        let subtitleColor = content.action == nil ? Theme.mutedText : Theme.gold
        let subtitle = Self.label(content.subtitle, font: .systemFont(ofSize: 12), color: subtitleColor)
        let textX = content.icon == nil ? 0 : Self.iconSize + Self.spacing
        let textWidth = closeButton.frame.minX - Self.spacing - textX
        let titleHeight = title.fittingSize.height
        let subtitleHeight = content.subtitle.isEmpty ? 0 : subtitle.fittingSize.height
        let top = ((bounds.height - titleHeight - subtitleHeight) / 2).rounded()
        title.frame = NSRect(x: textX, y: top, width: textWidth, height: titleHeight)
        subtitle.frame = NSRect(x: textX, y: top + titleHeight, width: textWidth, height: subtitleHeight)
        addSubview(title)
        addSubview(subtitle)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override var isFlipped: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        if action != nil, let hit, hit !== closeButton { return self }
        return hit
    }

    override func mouseDown(with event: NSEvent) {}

    override func mouseUp(with event: NSEvent) {
        guard let action, bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        action()
        onClose()
    }

    @objc private func closeClicked() {
        onClose()
    }

    private static func label(_ text: String, font: NSFont, color: NSColor) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = font
        label.textColor = color
        label.lineBreakMode = .byTruncatingTail
        return label
    }
}

/// Rounded-square ✕ button that brightens on hover.
private final class CloseButton: NSButton {
    private var isHovered = false {
        didSet { updateColors() }
    }

    init() {
        super.init(frame: .zero)
        isBordered = false
        imagePosition = .imageOnly
        image = NSImage(systemSymbolName: "xmark", accessibilityDescription: "Close")?
            .withSymbolConfiguration(.init(pointSize: 9, weight: .bold))
        // Keeps keyboard focus on the panel so every key reaches `onKey`; Space would otherwise press ✕.
        refusesFirstResponder = true
        wantsLayer = true
        layer?.cornerRadius = 7
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        updateColors()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseEntered(with event: NSEvent) { isHovered = true }

    override func mouseExited(with event: NSEvent) { isHovered = false }

    private func updateColors() {
        layer?.backgroundColor = Theme.text.withAlphaComponent(isHovered ? 0.2 : 0.1).cgColor
        contentTintColor = isHovered ? Theme.text : Theme.mutedText
    }
}
