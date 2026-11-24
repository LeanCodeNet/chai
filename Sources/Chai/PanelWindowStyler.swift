import AppKit
import SwiftUI

/// Rounds the corners of the menu bar panel so they match the cards inside.
///
/// SwiftUI's MenuBarExtra gives no control over its window shape, so this
/// reaches the hosting NSWindow and rounds whatever draws its background:
/// NSGlassEffectView (macOS 26+), NSVisualEffectView (older), or the
/// content view's layer as a last resort.
struct PanelWindowStyler: NSViewRepresentable {
    let cornerRadius: CGFloat

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async { apply(to: view.window) }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async { apply(to: nsView.window) }
    }

    private func apply(to window: NSWindow?) {
        guard let window, let contentView = window.contentView else { return }

        window.isOpaque = false
        window.backgroundColor = .clear

        // The background view may be the content view itself or its parent.
        let roots = [contentView.superview, contentView].compactMap { $0 }
        for root in roots {
            roundBackgrounds(in: root)
        }

        contentView.wantsLayer = true
        contentView.layer?.cornerRadius = cornerRadius
        contentView.layer?.cornerCurve = .continuous
        contentView.layer?.masksToBounds = true

        window.invalidateShadow()
    }

    private func roundBackgrounds(in view: NSView) {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *), let glass = view as? NSGlassEffectView {
            glass.cornerRadius = cornerRadius
        }
        #endif

        if let effect = view as? NSVisualEffectView {
            effect.maskImage = Self.roundedMask(radius: cornerRadius)
        }

        // Only walk a couple of levels: the backgrounds sit at the top of
        // the hierarchy, and we must not touch our own SwiftUI content.
        if view.subviews.count < 8 {
            for subview in view.subviews {
                if subview is NSVisualEffectView || isGlassView(subview) {
                    roundBackgrounds(in: subview)
                }
            }
        }
    }

    private func isGlassView(_ view: NSView) -> Bool {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            return view is NSGlassEffectView
        }
        #endif
        return false
    }

    /// Stretchable rounded-rect mask, the standard way to round a
    /// vibrancy (NSVisualEffectView) background.
    private static func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}
