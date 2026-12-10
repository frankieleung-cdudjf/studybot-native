// StudyBot v9 — 函数表达式解析与采样（供图形演示的函数图使用）
// 支持：数字、变量 x 与参数名、+ - * / ^、括号、sin/cos/tan/ln/log/sqrt/exp/abs。

import Foundation

struct ExprParser {
    private var chars: [Character]
    private var pos: Int = 0
    private var vars: [String: Double]

    init(_ expr: String, vars: [String: Double]) {
        self.chars = Array(expr.replacingOccurrences(of: " ", with: ""))
        self.vars = vars
    }

    mutating func eval() -> Double? {
        pos = 0
        guard let v = parseExpr(), pos == chars.count else { return nil }
        return v
    }

    private mutating func peek() -> Character? {
        pos < chars.count ? chars[pos] : nil
    }

    private mutating func parseExpr() -> Double? {
        guard var v = parseTerm() else { return nil }
        while let c = peek(), c == "+" || c == "-" {
            pos += 1
            guard let rhs = parseTerm() else { return nil }
            v = (c == "+") ? v + rhs : v - rhs
        }
        return v
    }

    private mutating func parseTerm() -> Double? {
        guard var v = parseFactor() else { return nil }
        while let c = peek(), c == "*" || c == "/" {
            pos += 1
            guard let rhs = parseFactor() else { return nil }
            if c == "*" { v *= rhs } else {
                if rhs == 0 { return nil }
                v /= rhs
            }
        }
        return v
    }

    private mutating func parseFactor() -> Double? {
        guard var base = parseUnary() else { return nil }
        while peek() == "^" {
            pos += 1
            guard let exp = parseUnary() else { return nil }
            base = pow(base, exp)
        }
        return base
    }

    private mutating func parseUnary() -> Double? {
        if peek() == "-" { pos += 1; guard let v = parseUnary() else { return nil }; return -v }
        if peek() == "+" { pos += 1; return parseUnary() }
        return parsePrimary()
    }

    private mutating func parsePrimary() -> Double? {
        guard let c = peek() else { return nil }
        if c == "(" {
            pos += 1
            guard let v = parseExpr() else { return nil }
            guard peek() == ")" else { return nil }
            pos += 1
            return v
        }
        if c.isNumber || c == "." {
            var num = ""
            while let ch = peek(), ch.isNumber || ch == "." { num.append(ch); pos += 1 }
            return Double(num)
        }
        if c.isLetter {
            var name = ""
            while let ch = peek(), ch.isLetter || ch.isNumber { name.append(ch); pos += 1 }
            if peek() == "(" {
                // 函数调用
                pos += 1
                guard let arg = parseExpr() else { return nil }
                guard peek() == ")" else { return nil }
                pos += 1
                switch name {
                case "sin": return sin(arg)
                case "cos": return cos(arg)
                case "tan": return tan(arg)
                case "ln": return arg > 0 ? log(arg) : nil
                case "log": return arg > 0 ? log10(arg) : nil
                case "sqrt": return arg >= 0 ? sqrt(arg) : nil
                case "exp": return exp(arg)
                case "abs": return abs(arg)
                default: return nil
                }
            }
            if name == "x" { return vars["x"] }
            if name == "pi" { return Double.pi }
            if name == "e" { return M_E }
            return vars[name]
        }
        return nil
    }
}

func evalExpr(_ expr: String, x: Double, params: [String: Double]) -> Double? {
    var vars = params
    vars["x"] = x
    var parser = ExprParser(expr, vars: vars)
    let v = parser.eval()
    guard let v, v.isFinite else { return nil }
    return v
}

// MARK: - 采样

struct PlotPoint: Identifiable {
    var id: Double { x }
    var x: Double
    var y: Double
}

/// 采样并按 |y|<=12 断开为多段（处理 tan / 对数渐近线，避免竖线贯穿全图）。
func sampleFunction(expr: String, params: [String: Double],
                    xRange: ClosedRange<Double> = -10...10, steps: Int = 400) -> [[PlotPoint]] {
    var segments: [[PlotPoint]] = []
    var current: [PlotPoint] = []
    let dx = (xRange.upperBound - xRange.lowerBound) / Double(steps)
    for i in 0...steps {
        let x = xRange.lowerBound + Double(i) * dx
        if let y = evalExpr(expr, x: x, params: params), abs(y) <= 12 {
            // 跳变过大视为渐近线断点
            if let last = current.last, abs(y - last.y) > 8 {
                segments.append(current); current = []
            }
            current.append(PlotPoint(x: x, y: y))
        } else {
            if !current.isEmpty { segments.append(current); current = [] }
        }
    }
    if !current.isEmpty { segments.append(current) }
    return segments.filter { $0.count >= 2 }
}

/// 零点（符号变号处线性插值）与极值点（相邻差分变号）。
func functionFeatures(segments: [[PlotPoint]]) -> (zeros: [Double], extrema: [PlotPoint]) {
var zeros: [Double] = []
var extrema: [PlotPoint] = []
    for seg in segments {
        guard seg.count >= 3 else { continue }
        for i in 1..<seg.count {
            let a = seg[i - 1], b = seg[i]
            if (a.y < 0 && b.y > 0) || (a.y > 0 && b.y < 0) {
                let t = abs(a.y) / (abs(a.y) + abs(b.y))
                zeros.append(a.x + (b.x - a.x) * t)
            }
        }
        for i in 1..<(seg.count - 1) {
            let prev = seg[i - 1].y, cur = seg[i].y, next = seg[i + 1].y
            if (cur > prev && cur > next) || (cur < prev && cur < next) {
extrema.append(PlotPoint(x: seg[i].x, y: cur))
            }
        }
    }
    return (zeros, extrema)
}

func formatNumber(_ v: Double, digits: Int = 2) -> String {
    if v.isNaN || v.isInfinite { return "—" }
    if abs(v) >= 1000 || (abs(v) < 0.01 && v != 0) { return String(format: "%g", v) }
    return String(format: "%.\(digits)f", v)
}
