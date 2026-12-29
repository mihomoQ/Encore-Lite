import UIKit
import ObjectiveC

// UIKit-only backports (no SwiftUI), shared by the iOS 16 and EncoreModern compat builds.

extension UIView {
    @_silgen_name("$sSo6UIViewC5UIKitE7animate14springDuration6bounce21initialSpringVelocity5delay7options10animations10completionySd_12CoreGraphics7CGFloatVANSdSo0A16AnimationOptionsVyyXEySbcSgtFZ")
    public class func encoreAnimate(springDuration: Double, bounce: CGFloat, initialSpringVelocity: CGFloat,
                                    delay: Double, options: UIView.AnimationOptions,
                                    animations: () -> Void, completion: ((Bool) -> Void)?) {
        withoutActuallyEscaping(animations) { animations in
        UIView.animate(withDuration: springDuration, delay: delay,
                       usingSpringWithDamping: min(1, max(0.01, 1 - bounce)),
                       initialSpringVelocity: initialSpringVelocity, options: options,
                       animations: animations, completion: completion)
        }
    }
}

@MainActor @_cdecl("encore_scroll_animating")
public func scrollAnimating(_ scroll: UIScrollView, _ command: Selector) -> Bool {
    if scroll.isDragging { return false }
    if scroll.isDecelerating { return true }
    guard let layer = scroll.layer.presentation() else { return false }
    return layer.bounds.origin != scroll.bounds.origin
}

@MainActor @_cdecl("encore_zoom_animating")
public func zoomAnimating(_ scroll: UIScrollView, _ command: Selector) -> Bool {
    scroll.isZoomBouncing || scroll.isZooming
}

@MainActor @_cdecl("encore_stop_scrolling")
public func stopScrolling(_ scroll: UIScrollView, _ command: Selector) {
    let origin = scroll.layer.presentation()?.bounds.origin ?? scroll.contentOffset
    scroll.setContentOffset(origin, animated: false)
    if scroll.isZooming { scroll.setZoomScale(scroll.zoomScale, animated: false) }
}

private final class SelectionCursor: UIView {
    private var blinks = false
    @objc var blinking: Bool {
        @objc(isBlinking) get { blinks }
        set { blinks = newValue }
    }
    @objc func resetBlinkAnimation() {}
}

private final class SelectionHighlight: UIView {
    @objc var selectionRects: NSArray = []
}

private final class SelectionHandle: UIView {
    @objc var direction: NSDirectionalRectEdge = .leading
    @objc var isVertical: Bool { direction == .leading || direction == .trailing }
    @objc var customShape: UIBezierPath?

    convenience init(_ direction: NSDirectionalRectEdge) {
        self.init(frame: .zero)
        self.direction = direction
    }

    @objc(preferredFrameForRect:)
    func preferredFrame(for rect: CGRect) -> CGRect { rect }
}

// UITextView on iOS 16 owns its selection UI. Native interactions in its
// array must always fail a cast to iOS 17's separate display interaction.
@objc(UITextSelectionDisplayInteraction)
@MainActor
public final class EncoreSelectionDisplayInteraction: NSObject, UIInteraction {
    public private(set) weak var view: UIView?
    @objc public private(set) weak var textInput: (any UITextInput)?
    @objc public private(set) weak var delegate: AnyObject?

    private var active = false
    @objc public var activated: Bool {
        @objc(isActivated) get { active }
        set { active = newValue }
    }

    @objc public var cursorView: UIView = SelectionCursor()
    @objc public var highlightView: UIView = SelectionHighlight()
    @objc public var handleViews: NSArray = [SelectionHandle(.leading), SelectionHandle(.trailing)]

    // Swift can check protocol conformance when bridging the handle array.
    // Use the protocols a client brings along, without requiring iOS 17.
    private static let viewProtocols: Void = {
        func adopt(_ type: UIView.Type, _ name: String) {
            if let p = NSProtocolFromString(name) { _ = class_addProtocol(type, p) }
        }
        adopt(SelectionCursor.self, "UITextCursorView")
        adopt(SelectionHighlight.self, "UITextSelectionHighlightView")
        adopt(SelectionHandle.self, "UITextSelectionHandleView")
    }()

    @objc(initWithTextInput:delegate:)
    public init(textInput: any UITextInput, delegate: AnyObject?) {
        self.textInput = textInput
        self.delegate = delegate
        super.init()
        _ = Self.viewProtocols
    }

    public func willMove(to view: UIView?) {}
    public func didMove(to view: UIView?) { self.view = view }

    // Keep the client's selection state without installing a second set of views.
    @objc public func setNeedsSelectionUpdate() {}
    @objc public func layoutManagedSubviews() {}
}

#if !ENCORE_MODERN  // the EncoreModern UIKit seam defines frame(in:)
extension UIPopoverPresentationControllerSourceItem {
    @MainActor
    @_silgen_name("$sSo41UIPopoverPresentationControllerSourceItemP5UIKitE5frame2inSo6CGRectVSgSo6UIViewC_tF")
    public func encoreFrame(in container: UIView) -> CGRect? {
        guard let source = (self as? UIView) ?? (self as? UIBarButtonItem)?.customView,
              source.window != nil else { return nil }
        #if TRACE_LAYOUT
        traceType(type(of: source), "source=\(source.convert(source.bounds, to: nil)) \(type(of: container))")
        #endif
        return source.convert(source.bounds, to: container)
    }
}
#endif
