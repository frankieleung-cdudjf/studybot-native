import SwiftUI

// MARK: - 参数实时调节层（整改线D）
// Victoria 三条原话的落点：
// 1) 参数面板贴 3D：ParamDock 紧贴舞台下方（详情页舞台+dock 固定、
//    内容区滚动），全屏模式底部浮层同样有 dock，调参时 3D 始终可见。
// 2) 每个参数可点数值键盘输入精确值（2/3、4.5、3π/4 均可），
//    滑杆/输入/快捷键三向同步，范围与非法输入有明确提示。
// 3) 角度类参数默认特殊角档位（π/12 步进，横杠分数 + 度数对照），
//    切「自由」才允许小数弧度/任意度数。
// 全 App 的 Slider 只允许出现在这里（param_audit.py 闸门校验）。

enum ParamUnit {
    case plain    // 普通数值
    case radian   // 弧度制角度（值本身是弧度）
    case degree   // 度数制角度（值本身是度）
}

struct ParamDescriptor: Identifiable {
    var key: String
    var label: String
    var range: ClosedRange<Double>
    var step: Double
    var defaultValue: Double
    var unit: ParamUnit
    var id: String { key }

    init(key: String, label: String, range: ClosedRange<Double>,
         step: Double, defaultValue: Double, unit: ParamUnit? = nil) {
        self.key = key
        self.label = label
        self.range = range
        self.step = step > 0 ? step : 0.1
        self.defaultValue = min(max(defaultValue, range.lowerBound),
                                range.upperBound)
        self.unit = unit ?? Self.classify(name: label, meaning: label,
                                          range: range)
    }

    /// 按参数名/含义/范围判定单位。α（指数）、ω（角频率）不是角度；
    /// θ/α/β/φ 在数据里均为角度（小范围弧度、大范围度数）。
    static func classify(name: String, meaning: String,
                         range: ClosedRange<Double>) -> ParamUnit {
        let text = name + meaning
        if meaning.contains("指数") || meaning.contains("角频率") {
            return .plain
        }
        if meaning.contains("弧度") || meaning.contains("初相") {
            return .radian
        }
        if text.contains("（度）") || text.contains("度数") {
            return .degree
        }
        let angleNames = ["θ", "α", "β", "φ"]
        if angleNames.contains(where: { name.hasPrefix($0) })
            || text.contains("倾角") || text.contains("夹角")
            || text.contains("转角") {
            return range.upperBound <= 6.5 ? .radian : .degree
        }
        if (name == "A" || name == "B" || name == "C"),
           meaning.contains("角"), range.upperBound >= 90 {
            return .degree
        }
        // fn-tan 的自变量 x∈[-π, π]、conic-locus 动点参数 t∈[0, 2π]
        if name == "x", range.lowerBound <= -3.14,
           range.upperBound >= 3.14, range.upperBound <= 3.2 {
            return .radian
        }
        if name == "t", abs(range.upperBound - 6.283) < 0.01,
           meaning.contains("动点") {
            return .radian
        }
        return .plain
    }

    var isAngle: Bool { unit != .plain }
    var isInteger: Bool { step >= 1 && unit == .plain }

    /// 特殊角档位（弧度：kπ/12；度数：15° 步进），已裁剪到参数范围
    var specialValues: [Double] {
        switch unit {
        case .radian:
            let unitStep = Double.pi / 12
            let lo = Int(ceil((range.lowerBound - 0.001) / unitStep))
            let hi = Int(floor((range.upperBound + 0.001) / unitStep))
            guard hi >= lo else { return [] }
            return (lo...hi).map {
                min(max(Double($0) * unitStep, range.lowerBound),
                    range.upperBound)
            }
        case .degree:
            let lo = Int(ceil((range.lowerBound - 0.001) / 15))
            let hi = Int(floor((range.upperBound + 0.001) / 15))
            guard hi >= lo else { return [] }
            return (lo...hi).map { Double($0) * 15 }
        case .plain:
            return []
        }
    }

    /// 普通参数常用值快捷键（在范围内、去重、至多 9 个）
    var quickValues: [(label: String, value: Double)] {
        if isAngle {
            return specialValues.map {
                (label: AngleFormat.chipLabel(value: $0, unit: unit),
                 value: $0)
            }
        }
        var candidates: [(String, Double)] = [
            (fmt(range.lowerBound), range.lowerBound),
            ("-2", -2), ("-1", -1),
            ("\\frac{-1}{2}", -0.5), ("0", 0),
            ("\\frac{1}{3}", 1.0 / 3.0), ("\\frac{1}{2}", 0.5),
            ("\\frac{2}{3}", 2.0 / 3.0),
            ("1", 1), ("1.5", 1.5), ("2", 2), ("3", 3),
            (fmt(range.upperBound), range.upperBound),
        ]
        if isInteger {
            candidates = candidates.filter {
                $0.1 == $0.1.rounded()
            }
        }
        var seen: [Double] = []
        var out: [(label: String, value: Double)] = []
        for (label, value) in candidates
        where value >= range.lowerBound - 1e-9
            && value <= range.upperBound + 1e-9 {
            if seen.contains(where: { abs($0 - value) < 1e-9 }) {
                continue
            }
            seen.append(value)
            out.append((label: label, value: value))
        }
        return Array(out.prefix(9))
    }

    func nearestSpecial(to value: Double) -> Double {
        specialValues.min(by: { abs($0 - value) < abs($1 - value) })
            ?? value
    }

    /// 当前值显示（角度带 π 分数/度数对照，横杠分数走 MathText）
    func displayText(_ value: Double) -> String {
        switch unit {
        case .radian: return AngleFormat.radianText(value)
        case .degree: return AngleFormat.degreeText(value)
        case .plain: return ParamParse.editableText(value)
        }
    }

    var rangeHint: String {
        switch unit {
        case .radian:
            return "范围 \(AngleFormat.radianText(range.lowerBound))"
                + " ~ \(AngleFormat.radianText(range.upperBound))"
                + "，可输 3π/4 或小数"
        case .degree:
            return "范围 \(fmt(range.lowerBound))° ~ "
                + "\(fmt(range.upperBound))°，可输 45 或 3π/4"
        case .plain:
            return "范围 \(fmt(range.lowerBound)) ~ "
                + "\(fmt(range.upperBound))，步进 \(fmt(step))"
                + "，可输 2/3、4.5"
        }
    }
}

extension ParamSpec {
    func descriptor(defaultValue: Double) -> ParamDescriptor {
        ParamDescriptor(key: key, label: label, range: range,
                        step: step, defaultValue: defaultValue)
    }
}

extension FunctionParam {
    func descriptor(key: String) -> ParamDescriptor {
        ParamDescriptor(
            key: key, label: label, range: safeRange, step: safeStep,
            defaultValue: safeDefault,
            unit: ParamDescriptor.classify(name: name, meaning: meaning,
                                           range: safeRange))
    }
}

// MARK: - 特殊角格式化（横杠分数 + 度数对照）

enum AngleFormat {
    private static func gcd(_ a: Int, _ b: Int) -> Int {
        b == 0 ? a : gcd(b, a % b)
    }

    /// kπ/12 的横杠分数文本，如 \frac{3π}{4}、π、-\frac{π}{6}、0
    static func piFraction(k: Int) -> String {
        if k == 0 { return "0" }
        let sign = k < 0 ? "-" : ""
        let g = gcd(abs(k), 12)
        let num = abs(k) / g
        let den = 12 / g
        if den == 1 {
            return num == 1 ? "\(sign)π" : "\(sign)\(num)π"
        }
        return num == 1
            ? "\(sign)\\frac{π}{\(den)}"
            : "\(sign)\\frac{\(num)π}{\(den)}"
    }

    /// 弧度值若落在特殊角档位（容差 0.002）返回档位序号 k
    static func specialK(radians: Double) -> Int? {
        let k = Int((radians / (Double.pi / 12)).rounded())
        return abs(Double(k) * Double.pi / 12 - radians) < 0.002
            ? k : nil
    }

    /// 弧度显示：特殊角给横杠分数+度数，自由值给小数弧度+度数
    static func radianText(_ radians: Double) -> String {
        let degrees = radians * 180 / Double.pi
        if let k = specialK(radians: radians) {
            return "\(piFraction(k: k))（\(k * 15)°）"
        }
        return "\(String(format: "%.3f", radians)) rad"
            + "（\(fmt(degrees))°）"
    }

    /// 度数显示：15° 倍数给度数+π 分数，其余给度数+小数弧度
    static func degreeText(_ degrees: Double) -> String {
        let k = Int((degrees / 15).rounded())
        if abs(Double(k) * 15 - degrees) < 0.01 {
            return "\(k * 15)°（\(piFraction(k: k))）"
        }
        let radians = degrees * Double.pi / 180
        return "\(fmt(degrees))°"
            + "（\(String(format: "%.3f", radians)) rad）"
    }

    static func chipLabel(value: Double, unit: ParamUnit) -> String {
        switch unit {
        case .radian:
            if let k = specialK(radians: value) {
                return piFraction(k: k)
            }
            return fmt(value)
        case .degree:
            return "\(fmt(value))°"
        case .plain:
            return fmt(value)
        }
    }

    /// 读数行：如 θ = \frac{3π}{4}（135°）
    static func readout(name: String, radians: Double) -> String {
        "\(name) = \(radianText(radians))"
    }

    static func degreeReadout(name: String, degrees: Double) -> String {
        "\(name) = \(degreeText(degrees))"
    }
}

// MARK: - 数值输入解析（分数 / π 表达式 / 百分号 / 度数后缀）

enum ParamParse {
    static func editableText(_ value: Double) -> String {
        if abs(value - value.rounded()) < 1e-9 {
            return String(format: "%.0f", value)
        }
        var s = String(format: "%.4f", value)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s
    }

    /// 解析用户输入；度数制参数输入 3π/4 自动换算成 135（度），
    /// 弧度制参数输入 45° 自动换算成弧度。
    static func parse(_ raw: String, unit: ParamUnit) -> Double? {
        var s = raw.trimmingCharacters(in: .whitespaces)
        s = s.replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "，", with: ".")
            .replacingOccurrences(of: "。", with: ".")
            .replacingOccurrences(of: "－", with: "-")
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "pi", with: "π",
                                  options: .caseInsensitive)
        var isPercent = false
        if s.hasSuffix("%") { isPercent = true; s.removeLast() }
        var inputIsDegrees = false
        if s.hasSuffix("°") || s.hasSuffix("度") {
            inputIsDegrees = true
            s.removeLast()
        }
        if s.hasSuffix("rad") { s = String(s.dropLast(3)) }
        guard !s.isEmpty else { return nil }

        let parts = s.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count <= 2 else { return nil }
        guard let numerator = factor(String(parts[0])) else { return nil }
        var value = numerator
        if parts.count == 2 {
            guard let denominator = factor(String(parts[1])),
                  abs(denominator) > 1e-12 else { return nil }
            value = numerator / denominator
        }
        if isPercent { value /= 100 }
        // 单位换算：输入带 ° 按度数理解；度数制参数输入 π 表达式
        // 得到的是弧度数值，换回度数存入。
        if inputIsDegrees, unit == .radian {
            value = value * Double.pi / 180
        } else if unit == .degree, s.contains("π") {
            value = value * 180 / Double.pi
        }
        return value.isFinite ? value : nil
    }

    /// 因子：数字、π、3π、-π、π*3、2*π 等
    private static func factor(_ s: String) -> Double? {
        if s.isEmpty { return nil }
        if !s.contains("π") { return Double(s) }
        let pieces = s.split(separator: "*", omittingEmptySubsequences: false)
        var result = 1.0
        for piece in pieces {
            let p = String(piece)
            if p == "π" || p == "+π" {
                result *= Double.pi
            } else if p == "-π" {
                result *= -Double.pi
            } else if p.hasSuffix("π") {
                let coeff = String(p.dropLast())
                if coeff.isEmpty || coeff == "+" {
                    result *= Double.pi
                } else if coeff == "-" {
                    result *= -Double.pi
                } else if let number = Double(coeff) {
                    result *= number * Double.pi
                } else {
                    return nil
                }
            } else if let number = Double(p) {
                result *= number
            } else {
                return nil
            }
        }
        return result
    }
}

// MARK: - 单参数编辑器（滑杆 + 数值输入 + 快捷键三向同步）

struct ParamValueEditor: View {
    var descriptor: ParamDescriptor
    @Binding var value: Double
    var compact: Bool = false

    @State private var text: String = ""
    @State private var errorText: String? = nil
    @State private var infoText: String? = nil
    @State private var freeMode: Bool = false
    @FocusState private var focused: Bool

    private var sliderBinding: Binding<Double> {
        Binding(
            get: { value },
            set: { newValue in
                errorText = nil
                infoText = nil
                if descriptor.isAngle, !freeMode {
                    value = descriptor.nearestSpecial(to: newValue)
                } else {
                    value = min(max(newValue, descriptor.range.lowerBound),
                                descriptor.range.upperBound)
                }
            })
    }

    private var sliderStep: Double {
        if descriptor.isAngle, !freeMode {
            return descriptor.unit == .radian
                ? Double.pi / 12 : 15
        }
        return descriptor.step
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(descriptor.label)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Spacer(minLength: 4)
                MathText(text: descriptor.displayText(value), size: 15,
                         weight: .semibold, color: Theme.cyan)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Theme.cyan.opacity(0.14), in: Capsule())
            }
            if descriptor.isAngle {
                HStack(spacing: 8) {
                    modeChip(title: "特殊角", selected: !freeMode) {
                        freeMode = false
                        value = descriptor.nearestSpecial(to: value)
                        syncText()
                    }
                    modeChip(title: "自由", selected: freeMode) {
                        freeMode = true
                    }
                    Spacer()
                    Text(freeMode ? "自由模式：可拖任意小数"
                                  : "特殊角档位：π/12 步进")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 6) {
                stepButton(icon: "minus") { nudge(-1) }
                Slider(value: sliderBinding, in: descriptor.range,
                       step: sliderStep)
                    .tint(Theme.violet)
                    .accessibilityLabel(descriptor.label)
                stepButton(icon: "plus") { nudge(1) }
            }
            HStack(spacing: 8) {
                TextField("点此输入精确值", text: $text)
                    .keyboardType(.numbersAndPunctuation)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.done)
                    .focused($focused)
                    .onSubmit { commit() }
                    .font(.body.monospacedDigit())
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(Theme.card,
                                in: RoundedRectangle(cornerRadius: 12,
                                                     style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12,
                                         style: .continuous)
                            .stroke(errorText == nil
                                    ? Theme.cardStroke : Color.red,
                                    lineWidth: errorText == nil ? 1 : 1.5))
                    .accessibilityLabel("\(descriptor.label)数值输入")
                Button("确定") { commit() }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .background(Theme.heroGradient, in: Capsule())
                    .foregroundStyle(.white)
                    .buttonStyle(PressableStyle(scale: 0.94))
            }
            if focused {
                HStack(spacing: 8) {
                    ForEach(["π", "/", "-", "."], id: \.self) { symbol in
                        Button(symbol) { text += symbol }
                            .font(.body.weight(.semibold))
                            .frame(minWidth: 48, minHeight: 40)
                            .background(Theme.violet.opacity(0.12),
                                        in: Capsule())
                            .foregroundStyle(Theme.violet)
                    }
                    Spacer()
                    Button("收起键盘") { focused = false }
                        .font(.caption.weight(.semibold))
                        .frame(minHeight: 40)
                        .foregroundStyle(.secondary)
                }
            }
            if !compact || descriptor.isAngle {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(descriptor.quickValues.enumerated()),
                                id: \.offset) { _, quick in
                            let selected =
                                abs(quick.value - value) < 0.002
                            Button {
                                errorText = nil
                                infoText = nil
                                value = min(
                                    max(quick.value,
                                        descriptor.range.lowerBound),
                                    descriptor.range.upperBound)
                                syncText()
                            } label: {
                                MathText(
                                    text: quick.label, size: 14,
                                    weight: selected ? .bold : .medium,
                                    color: selected ? .white : .primary)
                                    .padding(.horizontal, 12)
                                    .frame(minHeight: 40)
                                    .background {
                                        if selected {
                                            Capsule()
                                                .fill(Theme.heroGradient)
                                        } else {
                                            Capsule()
                                                .fill(Theme.violet
                                                    .opacity(0.10))
                                        }
                                    }
                            }
                            .buttonStyle(PressableStyle(scale: 0.93))
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            if let errorText {
                Label(errorText, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.red)
            } else if let infoText {
                Text(infoText)
                    .font(.caption)
                    .foregroundStyle(Theme.mint)
            }
            if !compact {
                Text(descriptor.rangeHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear { syncText() }
        .onChange(of: value) { _, _ in
            if !focused { syncText() }
        }
        .onChange(of: focused) { _, isFocused in
            if !isFocused, text != editableCurrent {
                commit()
            }
        }
    }

    private var editableCurrent: String {
        switch descriptor.unit {
        case .radian:
            if let k = AngleFormat.specialK(radians: value) {
                // 输入框里用可解析的 π 分数写法
                let divisors: [Int] = [12, 6, 4, 3, 2, 1]
                var g = 1
                for d in divisors where k % d == 0 && 12 % d == 0 {
                    g = d
                    break
                }
                let num = k / g
                let den = 12 / g
                if num == 0 { return "0" }
                if den == 1 {
                    return num == 1 ? "π" : "\(num)π"
                }
                return num == 1 ? "π/\(den)" : "\(num)π/\(den)"
            }
            return ParamParse.editableText(value)
        case .degree, .plain:
            return ParamParse.editableText(value)
        }
    }

    private func syncText() { text = editableCurrent }

    private func modeChip(title: String, selected: Bool,
                          action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                action()
            }
        } label: {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(selected ? Color.white : Color.primary)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background {
                    if selected {
                        Capsule().fill(Theme.heroGradient)
                    } else {
                        Capsule().fill(Theme.violet.opacity(0.10))
                    }
                }
        }
        .buttonStyle(PressableStyle(scale: 0.93))
    }

    private func stepButton(icon: String,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.body.weight(.bold))
                .foregroundStyle(Theme.violet)
                .frame(width: 40, height: 44)
                .background(Theme.violet.opacity(0.10), in: Circle())
        }
        .buttonStyle(PressableStyle(scale: 0.9))
        .accessibilityLabel(icon == "plus" ? "增大" : "减小")
    }

    private func nudge(_ direction: Double) {
        errorText = nil
        infoText = nil
        if descriptor.isAngle, !freeMode {
            let specials = descriptor.specialValues
            if direction > 0 {
                value = specials.first(where: { $0 > value + 0.002 })
                    ?? descriptor.range.upperBound
            } else {
                value = specials.last(where: { $0 < value - 0.002 })
                    ?? descriptor.range.lowerBound
            }
        } else {
            value = min(max(value + direction * descriptor.step,
                            descriptor.range.lowerBound),
                        descriptor.range.upperBound)
        }
        syncText()
    }

    private func commit() {
        guard let parsed = ParamParse.parse(text, unit: descriptor.unit)
        else {
            errorText = "无法识别「\(text)」，请输入如 2/3、4.5"
                + (descriptor.isAngle ? "、3π/4" : "")
            infoText = nil
            return
        }
        guard parsed >= descriptor.range.lowerBound - 1e-9,
              parsed <= descriptor.range.upperBound + 1e-9 else {
            errorText = "\(ParamParse.editableText(parsed)) 超出范围 "
                + "[\(fmt(descriptor.range.lowerBound)), "
                + "\(fmt(descriptor.range.upperBound))]，未改动原值"
            infoText = nil
            return
        }
        var newValue = min(max(parsed, descriptor.range.lowerBound),
                           descriptor.range.upperBound)
        var note: String? = nil
        if descriptor.isInteger, newValue != newValue.rounded() {
            newValue = newValue.rounded()
            note = "该参数按整数步进，已取整为 \(fmt(newValue))"
        } else if descriptor.isAngle, !freeMode {
            let snapped = descriptor.nearestSpecial(to: newValue)
            if abs(snapped - newValue) > 0.002 {
                note = "特殊角模式已吸附到 "
                    + descriptor.displayText(snapped)
                    + "；要任意小数请切「自由」"
                newValue = snapped
            }
        } else if !descriptor.isAngle {
            // 精确值（如 2/3）不按滑杆步进取整，保留原值并明说
            let grid = (newValue / descriptor.step).rounded()
                * descriptor.step
            if abs(grid - newValue) > 1e-9 {
                note = "已按精确值 \(ParamParse.editableText(newValue))"
                    + " 设置（滑杆步进 \(fmt(descriptor.step)) 不取整）"
            }
        }
        value = newValue
        errorText = nil
        infoText = note
        focused = false
        syncText()
    }
}

// MARK: - 参数 Dock（紧贴 3D 舞台下方 / 全屏底部浮层）

struct ParamDock: View {
    var descriptors: [ParamDescriptor]
    var bindingFor: (ParamDescriptor) -> Binding<Double>
    var onReset: (() -> Void)? = nil
    var readoutLines: [String] = []
    var floating: Bool = false
    /// 矮屏紧凑档：隐藏 Dock 内读数行与范围提示（全量读数仍在滚动区）
    var compact: Bool = false

    @State private var expanded: Bool = true
    @State private var showAll: Bool = false
    @State private var selectedKey: String = ""

    private var selected: ParamDescriptor? {
        descriptors.first(where: { $0.key == selectedKey })
            ?? descriptors.first
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Label("参数调节", systemImage: "slider.horizontal.3")
                    .font(.headline)
                    .foregroundStyle(Theme.violet)
                Text("贴舞台 · 实时变形")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if descriptors.count > 1 {
                    Button(showAll ? "单个" : "全部") {
                        withAnimation(.spring(response: 0.4,
                                              dampingFraction: 0.8)) {
                            showAll.toggle()
                        }
                    }
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 12)
                    .frame(minHeight: 36)
                    .background(Theme.violet.opacity(0.12), in: Capsule())
                    .foregroundStyle(Theme.violet)
                }
                if let onReset {
                    Button {
                        withAnimation(.spring(response: 0.45,
                                              dampingFraction: 0.8)) {
                            onReset()
                        }
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.body.weight(.semibold))
                            .frame(width: 40, height: 40)
                    }
                    .foregroundStyle(Theme.violet)
                    .accessibilityLabel("恢复默认参数")
                }
                Button {
                    withAnimation(.spring(response: 0.4,
                                          dampingFraction: 0.8)) {
                        expanded.toggle()
                    }
                } label: {
                    Image(systemName: expanded
                          ? "chevron.down" : "chevron.up")
                        .font(.body.weight(.bold))
                        .frame(width: 40, height: 40)
                }
                .foregroundStyle(.secondary)
                .accessibilityLabel(expanded ? "收起参数面板" : "展开参数面板")
            }
            if expanded {
                if !compact, !readoutLines.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(readoutLines.prefix(2).enumerated()),
                                id: \.offset) { _, line in
                            MathText(text: line, size: 14,
                                     weight: .medium)
                        }
                    }
                }
                if descriptors.count > 1, !showAll {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(descriptors) { descriptor in
                                let isSelected =
                                    descriptor.key == selected?.key
                                Button {
                                    withAnimation(.spring(
                                        response: 0.38,
                                        dampingFraction: 0.75)) {
                                        selectedKey = descriptor.key
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(descriptor.label)
                                            .font(.caption.weight(.bold))
                                            .lineLimit(1)
                                        MathText(
                                            text: descriptor.displayText(
                                                bindingFor(descriptor)
                                                    .wrappedValue),
                                            size: 13,
                                            weight: .semibold,
                                            color: isSelected
                                                ? .white : Theme.cyan)
                                    }
                                    .foregroundStyle(isSelected
                                                     ? Color.white
                                                     : Color.primary)
                                    .padding(.horizontal, 12)
                                    .frame(minHeight: 40)
                                    .background {
                                        if isSelected {
                                            Capsule()
                                                .fill(Theme.heroGradient)
                                        } else {
                                            Capsule()
                                                .fill(Theme.violet
                                                    .opacity(0.10))
                                        }
                                    }
                                }
                                .buttonStyle(PressableStyle(scale: 0.93))
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
                if showAll {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            ForEach(descriptors) { descriptor in
                                ParamValueEditor(
                                    descriptor: descriptor,
                                    value: bindingFor(descriptor),
                                    compact: compact)
                                    .id(descriptor.key)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .frame(maxHeight: 320)
                } else if let selected {
                    ParamValueEditor(descriptor: selected,
                                     value: bindingFor(selected),
                                     compact: compact)
                        .id(selected.key)
                }
            }
        }
        .padding(12)
        .background {
            if floating {
                RoundedRectangle(cornerRadius: Theme.corner,
                                 style: .continuous)
                    .fill(.ultraThinMaterial)
            } else {
                RoundedRectangle(cornerRadius: Theme.corner,
                                 style: .continuous)
                    .fill(Theme.card)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner,
                             style: .continuous)
                .stroke(Theme.violet.opacity(0.25), lineWidth: 1))
        .shadow(color: .black.opacity(0.10), radius: 10, x: 0, y: 4)
    }
}
