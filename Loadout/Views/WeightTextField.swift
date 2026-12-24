import SwiftUI
import UIKit

enum KeyboardHelper {
    static func dismiss() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}

struct WeightTextField: View {
    @Binding var weight: Double
    var minWeight: Double = 0
    var font: Font = .subheadline.weight(.bold).monospacedDigit()
    var textColor: Color = .white
    var unitLabel: String? = "lb"
    var minWidth: CGFloat = 46
    var maxWidth: CGFloat = 58
    var minHeight: CGFloat? = nil
    var cornerRadius: CGFloat = 8

    @State private var text: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            TextField("0", text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .font(font)
                .foregroundStyle(textColor)
                .tint(LoadoutTheme.pulseRed)
                .focused($isFocused)
                .minimumScaleFactor(0.72)
                .submitLabel(.done)
                .onSubmit {
                    commitAndFormat()
                    isFocused = false
                }

            if let unitLabel {
                Text(unitLabel)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .frame(minWidth: minWidth, maxWidth: maxWidth, minHeight: minHeight)
        .padding(.horizontal, 4)
        .padding(.vertical, unitLabel == nil ? 4 : 3)
        .background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(isFocused ? LoadoutTheme.crimson.opacity(0.14) : Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(
                    isFocused ? LoadoutTheme.crimson.opacity(0.85) : Color.white.opacity(0.10),
                    lineWidth: isFocused ? 1.2 : 0.75
                )
        )
        .contentShape(Rectangle())
        .onTapGesture {
            isFocused = true
        }
        .onAppear {
            text = PlateCalculator.formatWeight(weight)
        }
        .onChange(of: weight) { _, newValue in
            if isFocused && (Double(text) == newValue || (newValue == 0 && text.isEmpty)) {
                return
            }
            text = PlateCalculator.formatWeight(newValue)
        }
        .onChange(of: isFocused) { _, focused in
            if focused {
                text = weight == 0 ? "" : PlateCalculator.formatWeight(weight)
            } else {
                commitAndFormat()
            }
        }
        .onChange(of: text) { _, newValue in
            guard isFocused else { return }
            let sanitized = Self.sanitizeDecimalInput(newValue)
            if sanitized != newValue {
                text = sanitized
                return
            }
            if sanitized.isEmpty {
                if minWeight == 0 {
                    weight = 0
                }
                return
            }
            if let parsed = Double(sanitized), parsed >= minWeight {
                weight = min(parsed, 9999)
            }
        }
    }

    private func commitAndFormat() {
        weight = min(max(minWeight, weight), 9999)
        text = PlateCalculator.formatWeight(weight)
    }

    private static func sanitizeDecimalInput(_ input: String) -> String {
        let normalized = input.replacingOccurrences(of: ",", with: ".")
        var result = ""
        var hasDecimal = false
        var decimalsCount = 0

        for char in normalized {
            if char.isWholeNumber {
                if hasDecimal {
                    if decimalsCount >= 2 { continue }
                    decimalsCount += 1
                }
                result.append(char)
            } else if char == "." && !hasDecimal {
                hasDecimal = true
                result.append(char)
            }
        }
        return result
    }
}
