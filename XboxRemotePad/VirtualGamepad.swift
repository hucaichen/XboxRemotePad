import SwiftUI
import WebKit

final class VirtualGamepadManager: ObservableObject {
    weak var webView: WKWebView?
    @Published var isVisible: Bool = true

    func setButton(_ index: Int, pressed: Bool) {
        let value = pressed ? 1.0 : 0.0
        let js = "window.__setVirtualButton(\(index), \(pressed), \(value));"
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }

    func setAxes(xIndex: Int, yIndex: Int, x: Double, y: Double) {
        let js = "window.__setVirtualAxes(\(xIndex), \(yIndex), \(x), \(y));"
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }

    static let injectionScript = """
    (function() {
        const buttons = Array.from({ length: 17 }, () => ({ pressed: false, touched: false, value: 0.0 }));
        const axes = [0.0, 0.0, 0.0, 0.0];
        let connectedFired = false;

        const virtualPad = {
            id: "Xbox Wireless Controller (STANDARD GAMEPAD)",
            index: 0,
            connected: true,
            mapping: "standard",
            axes: axes,
            buttons: buttons,
            timestamp: performance.now()
        };

        function ensureConnected() {
            if (!connectedFired) {
                connectedFired = true;
                window.dispatchEvent(new GamepadEvent("gamepadconnected", { gamepad: virtualPad }));
            }
        }

        window.__setVirtualButton = function(idx, pressed, val) {
            ensureConnected();
            if (buttons[idx]) {
                buttons[idx] = { pressed: pressed, touched: pressed, value: val };
                virtualPad.timestamp = performance.now();
            }
        };

        window.__setVirtualAxes = function(xIdx, yIdx, x, y) {
            ensureConnected();
            axes[xIdx] = x;
            axes[yIdx] = y;
            virtualPad.timestamp = performance.now();
        };

        const origGetGamepads = navigator.getGamepads ? navigator.getGamepads.bind(navigator) : () => [];
        navigator.getGamepads = function() {
            const realPads = Array.from(origGetGamepads() || []);
            const hasReal = realPads.some(p => p && p.connected);
            return hasReal ? realPads : [virtualPad, null, null, null];
        };
    })();
    """
}

// 單一按鍵獨立拖曳、縮放、透明度容器
struct DraggableControl<Content: View>: View {
    let id: PadControlID
    let canvasSize: CGSize
    @ObservedObject var settings: PadSettings
    @ViewBuilder let content: () -> Content

    @State private var dragStartRel: CGPoint?

    var body: some View {
        let cfg = settings.config(for: id)
        let isSelected = settings.isEditMode && settings.selectedID == id
        let posX = cfg.relX * max(canvasSize.width, 1)
        let posY = cfg.relY * max(canvasSize.height, 1)

        content()
            .allowsHitTesting(!settings.isEditMode)
            .padding(4)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        isSelected ? Color.green : (settings.isEditMode ? Color.white.opacity(0.45) : Color.clear),
                        style: StrokeStyle(lineWidth: isSelected ? 2.5 : 1, dash: isSelected ? [] : [4])
                    )
            )
            .contentShape(Rectangle())
            .scaleEffect(cfg.scale)
            .opacity(settings.isEditMode ? max(cfg.opacity, 0.55) : cfg.opacity)
            .position(x: posX, y: posY)
            .gesture(
                settings.isEditMode ?
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        settings.selectedID = id
                        if dragStartRel == nil {
                            dragStartRel = CGPoint(x: cfg.relX, y: cfg.relY)
                        }
                        let base = dragStartRel ?? CGPoint(x: cfg.relX, y: cfg.relY)
                        let w = max(canvasSize.width, 1)
                        let h = max(canvasSize.height, 1)
                        let newX = min(max(base.x + value.translation.width / w, 0.04), 0.96)
                        let newY = min(max(base.y + value.translation.height / h, 0.06), 0.94)
                        settings.update(id) { c in
                            c.relX = newX
                            c.relY = newY
                        }
                    }
                    .onEnded { _ in
                        dragStartRel = nil
                        settings.save()
                    }
                : nil
            )
    }
}

struct VirtualGamepadOverlay: View {
    @ObservedObject var gamepad: VirtualGamepadManager
    @ObservedObject var settings: PadSettings

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // 肩鍵與扳機
                DraggableControl(id: .lt, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "LT", width: 68, height: 40, hapticStyle: .heavy) { gamepad.setButton(6, pressed: $0) }
                }
                DraggableControl(id: .lb, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "LB", width: 68, height: 40) { gamepad.setButton(4, pressed: $0) }
                }
                DraggableControl(id: .rt, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "RT", width: 68, height: 40, hapticStyle: .heavy) { gamepad.setButton(7, pressed: $0) }
                }
                DraggableControl(id: .rb, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "RB", width: 68, height: 40) { gamepad.setButton(5, pressed: $0) }
                }

                // 十字鍵（4 顆完全獨立）
                DraggableControl(id: .dpadUp, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "▲", width: 46, height: 42) { gamepad.setButton(12, pressed: $0) }
                }
                DraggableControl(id: .dpadDown, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "▼", width: 46, height: 42) { gamepad.setButton(13, pressed: $0) }
                }
                DraggableControl(id: .dpadLeft, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "◀", width: 46, height: 42) { gamepad.setButton(14, pressed: $0) }
                }
                DraggableControl(id: .dpadRight, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "▶", width: 46, height: 42) { gamepad.setButton(15, pressed: $0) }
                }

                // 雙搖桿與 L3 / R3
                DraggableControl(id: .ls, canvasSize: geo.size, settings: settings) {
                    VirtualThumbstick(label: "LS") { x, y in
                        gamepad.setAxes(xIndex: 0, yIndex: 1, x: x, y: y)
                    }
                }
                DraggableControl(id: .rs, canvasSize: geo.size, settings: settings) {
                    VirtualThumbstick(label: "RS") { x, y in
                        gamepad.setAxes(xIndex: 2, yIndex: 3, x: x, y: y)
                    }
                }
                DraggableControl(id: .l3, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "L3", width: 46, height: 34, hapticStyle: .light) { gamepad.setButton(10, pressed: $0) }
                }
                DraggableControl(id: .r3, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "R3", width: 46, height: 34, hapticStyle: .light) { gamepad.setButton(11, pressed: $0) }
                }

                // 系統鍵
                DraggableControl(id: .view, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "View", width: 52, height: 34, hapticStyle: .light) { gamepad.setButton(8, pressed: $0) }
                }
                DraggableControl(id: .xbox, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "Xbox", width: 48, height: 48, tint: .green, isCircle: true, hapticStyle: .heavy) { gamepad.setButton(16, pressed: $0) }
                }
                DraggableControl(id: .menu, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "Menu", width: 52, height: 34, hapticStyle: .light) { gamepad.setButton(9, pressed: $0) }
                }

                // ABXY（4 顆完全獨立）
                DraggableControl(id: .y, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "Y", width: 54, height: 54, tint: .yellow, isCircle: true) { gamepad.setButton(3, pressed: $0) }
                }
                DraggableControl(id: .x, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "X", width: 54, height: 54, tint: .blue, isCircle: true) { gamepad.setButton(2, pressed: $0) }
                }
                DraggableControl(id: .b, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "B", width: 54, height: 54, tint: .red, isCircle: true) { gamepad.setButton(1, pressed: $0) }
                }
                DraggableControl(id: .a, canvasSize: geo.size, settings: settings) {
                    PadButton(label: "A", width: 54, height: 54, tint: .green, isCircle: true) { gamepad.setButton(0, pressed: $0) }
                }
            }
        }
    }
}

// 頂部單一按鍵編輯工具列
struct SingleButtonEditorBar: View {
    @ObservedObject var settings: PadSettings

    var body: some View {
        let selected = settings.selectedID
        let cfg = settings.config(for: selected)

        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Text("拖曳任一按鍵調位置・點選單獨調大小與透明度")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))

                Spacer()

                Button("重置此鍵") {
                    settings.resetSingle(selected)
                }
                .font(.caption.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.white.opacity(0.15), in: Capsule())
                .foregroundStyle(.white)

                Button("全部重置") {
                    settings.resetAll()
                }
                .font(.caption.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.orange.opacity(0.35), in: Capsule())
                .foregroundStyle(.orange)

                Button("保存完成") {
                    settings.save()
                    settings.isEditMode = false
                }
                .font(.caption.bold())
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(.green, in: Capsule())
                .foregroundStyle(.black)
            }

            HStack(spacing: 16) {
                Text(selected.displayName)
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.green, in: Capsule())
                    .foregroundStyle(.black)

                HStack(spacing: 6) {
                    Text("大小 \(Int(cfg.scale * 100))%")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.white)
                    Slider(
                        value: Binding(
                            get: { settings.config(for: selected).scale },
                            set: { newVal in
                                settings.update(selected) { $0.scale = newVal }
                            }
                        ),
                        in: 0.6...1.6,
                        step: 0.05
                    )
                    .frame(width: 120)
                }

                HStack(spacing: 6) {
                    Text("透明 \(Int(cfg.opacity * 100))%")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.white)
                    Slider(
                        value: Binding(
                            get: { settings.config(for: selected).opacity },
                            set: { newVal in
                                settings.update(selected) { $0.opacity = newVal }
                            }
                        ),
                        in: 0.2...1.0,
                        step: 0.05
                    )
                    .frame(width: 120)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.black.opacity(0.82), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(.green.opacity(0.6), lineWidth: 1)
        )
    }
}

struct PadButton: View {
    let label: String
    var width: CGFloat = 52
    var height: CGFloat = 52
    var tint: Color = .white
    var isCircle: Bool = false
    var hapticStyle: UIImpactFeedbackGenerator.FeedbackStyle = .medium
    let onPressChanged: (Bool) -> Void

    @State private var isPressed = false

    var body: some View {
        Text(label)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(isPressed ? .black : tint)
            .frame(width: width, height: height)
            .background(
                Group {
                    if isCircle {
                        Circle()
                            .fill(isPressed ? tint.opacity(0.85) : .black.opacity(0.38))
                            .overlay(Circle().stroke(tint.opacity(0.65), lineWidth: 1.5))
                    } else {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(isPressed ? tint.opacity(0.85) : .black.opacity(0.38))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(tint.opacity(0.65), lineWidth: 1.5))
                    }
                }
            )
            .scaleEffect(isPressed ? 0.92 : 1.0)
            .animation(.easeOut(duration: 0.08), value: isPressed)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressed {
                            isPressed = true
                            HapticManager.impact(hapticStyle)
                            onPressChanged(true)
                        }
                    }
                    .onEnded { _ in
                        isPressed = false
                        onPressChanged(false)
                    }
            )
    }
}

struct VirtualThumbstick: View {
    var label: String = ""
    let onMove: (Double, Double) -> Void
    private let radius: CGFloat = 54
    @State private var knobOffset: CGSize = .zero
    @State private var hitEdge: Bool = false

    var body: some View {
        ZStack {
            Circle()
                .fill(.black.opacity(0.32))
                .overlay(Circle().stroke(.white.opacity(0.45), lineWidth: 1.5))
                .frame(width: radius * 2, height: radius * 2)

            Circle()
                .fill(.white.opacity(0.65))
                .frame(width: 44, height: 44)
                .overlay(
                    Text(label)
                        .font(.caption2.bold())
                        .foregroundStyle(.black.opacity(0.75))
                )
                .offset(knobOffset)
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let dx = value.location.x - radius
                    let dy = value.location.y - radius
                    let dist = sqrt(dx * dx + dy * dy)
                    let clamped = min(dist, radius)
                    let angle = atan2(dy, dx)
                    knobOffset = CGSize(width: cos(angle) * clamped, height: sin(angle) * clamped)

                    if dist >= radius && !hitEdge {
                        hitEdge = true
                        HapticManager.impact(.light)
                    } else if dist < radius {
                        hitEdge = false
                    }

                    onMove(Double(knobOffset.width / radius), Double(knobOffset.height / radius))
                }
                .onEnded { _ in
                    knobOffset = .zero
                    hitEdge = false
                    onMove(0.0, 0.0)
                }
        )
    }
}
