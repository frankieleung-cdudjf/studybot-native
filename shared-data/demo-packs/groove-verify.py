#!/usr/bin/env python3
"""圆槽/弧面滑块 — 真实约束动力学参考实现与数值校验（v94-groove）.

物理模型（与 iOS True3DViews.swift / Android True3DView.kt 内嵌的同一套实现逐行对应）：
- 光滑水平平台，右侧实心四分之一圆弧滑块（弧半径 R，弧底 B，弧口 M）。
  圆心 C 在弧底正上方 R 处：C=(S, R)，S 为弧底 B 的地面坐标。
  球在弧上用角 phi 描述（phi=0 在弧底，phi=90° 在弧口，弧口切线竖直）：
      球位置（地面系，质点模型） x = S + R*sin(phi),  y = R*(1-cos(phi))
- 水平动量守恒（外力只有重力与地面支持力，水平分量为零）：
      V = (m*v0 - m*R*cos(phi)*phidot) / (m+M)      （V 为滑块速度）
- 弧面约束拉格朗日方程（广义坐标 phi，S 由动量守恒消去）：
      phiddot = [ -(m/(m+M))*sin(phi)*cos(phi)*phidot^2 - (g/R)*sin(phi) ]
                / [ 1 - (m/(m+M))*cos(phi)^2 ]
  积分方法：RK4，dt=0.0005 s。
- 离口后：抛体（水平速度保持 = 离口瞬间滑块速度，竖直自由落体），滑块匀速；
  落回弧口时相对水平位移为零（vx == V），恰好落回弧口，沿曲面回滑。
- 质点近似：动力学按质点（球心在半径 R 的弧上，水平段球心高度 y=0）计算；
  渲染时球心沿同一 phi 向圆心方向偏置球半径 rb=0.12 m（渲染位置
  x=S+(R-rb)*sin(phi), y=R-(R-rb)*cos(phi)，水平段渲染 y=rb），使球面贴合轨道，
  锚点数值不受影响。

校验锚点（m:M=1:3, R=1 m, g=9.8）：
- v0=4.0 -> 最高点共速 1.00 m/s（不离口，h_max=0.612 m）
- v0=8.0 -> 飞出后水平共速 2.00 m/s；末态弹性分离：小球 -4.00，滑块 +4.00 m/s
"""
import math, sys

G = 9.8
DT = 0.0005
RB = 0.12  # 球半径（仅渲染偏置）

def phiddot(phi, phidot, m, M, R):
    mu = m / (m + M)
    num = -mu * math.sin(phi) * math.cos(phi) * phidot * phidot - (G / R) * math.sin(phi)
    den = 1.0 - mu * math.cos(phi) ** 2
    return num / den

def groove_V(phi, phidot, v0, m, M, R):
    return (m * v0 - m * R * math.cos(phi) * phidot) / (m + M)

def simulate(v0, m, M, R, x0=-2.2):
    """返回 (samples, events)。samples: 每步字典；events: 事件时刻字典。"""
    samples = []   # t, bx, by, vx, vy, S, V, phase
    events = {}
    t = 0.0
    # ---- 阶段 A：水平接近（质点模型：球心高度 y=0；渲染时再加 rb）----
    bx, by = x0, 0.0
    S, V = 0.0, 0.0
    while bx < S:
        samples.append(dict(t=t, bx=bx, by=by, vx=v0, vy=0.0, S=S, V=0.0, phase=0))
        bx += v0 * DT
        t += DT
    events["t_contact"] = t
    # ---- 阶段 B/C：弧面 + 抛体（可多次进出）----
    phi, phidot = 0.0, v0 / R
    exited = False
    turn_t = None
    while True:
        # RK4 一步（状态 phi, phidot, S）
        def deriv(ph, pd):
            return pd, phiddot(ph, pd, m, M, R), groove_V(ph, pd, v0, m, M, R)
        k1 = deriv(phi, phidot)
        k2 = deriv(phi + 0.5*DT*k1[0], phidot + 0.5*DT*k1[1])
        k3 = deriv(phi + 0.5*DT*k2[0], phidot + 0.5*DT*k2[1])
        k4 = deriv(phi + DT*k3[0], phidot + DT*k3[1])
        phi_n = phi + DT/6*(k1[0] + 2*k2[0] + 2*k3[0] + k4[0])
        phidot_n = phidot + DT/6*(k1[1] + 2*k2[1] + 2*k3[1] + k4[1])
        S_n = S + DT/6*(k1[2] + 2*k2[2] + 2*k3[2] + k4[2])
        prev_phidot = phidot
        phi, phidot, S = phi_n, phidot_n, S_n
        t += DT
        # 事件边界处先钳制 phi 再算 V：离口时 cos(phi)=0 使 V 精确等于共速值，
        # 分离时 cos(phi)=1 使动量恒等式精确成立（不钳制会有一步 RK4 过冲误差）。
        if phi >= math.pi / 2 and phidot > 0:
            phi = math.pi / 2
        if phi <= 0 and phidot < 0:
            phi = 0.0
        V = groove_V(phi, phidot, v0, m, M, R)
        bx = S + R * math.sin(phi)
        by = R * (1 - math.cos(phi))
        vx = V + R * math.cos(phi) * phidot
        vy = R * math.sin(phi) * phidot
        phase = 2 if (not exited and prev_phidot * phidot < 0) else (1 if not exited else 4)
        samples.append(dict(t=t, bx=bx, by=by, vx=vx, vy=vy, S=S, V=V, phase=phase))
        # 转向（最高点，不离口）
        if not exited and prev_phidot > 0 and phidot <= 0:
            turn_t = t
            events["t_turn"] = t
            events["phi_max"] = phi
            events["V_turn"] = V
            events["h_max"] = by
            # 最高点定格 0.4 s（与视频“最高点定格·共速”一致）
            for _ in range(int(0.4 / DT)):
                t += DT
                samples.append(dict(t=t, bx=bx, by=by, vx=vx, vy=vy, S=S, V=V, phase=3))
            # 继续下滑（phidot 已为负）
        # 离口
        if phi >= math.pi / 2 and phidot > 0:
            events["t_exit"] = t
            events["V_exit"] = V
            events["vy_exit"] = R * phidot
            exited = True
            vx_f, vy_f = V, R * phidot
            bx_exit, by_exit, S_exit = bx, by, S
            # ---- 阶段 C：抛体（解析解，零能量误差；不用数值积分）----
            # bx = bx_exit + vx_f*tau, by = R + vy_f*tau - g*tau^2/2, vy = vy_f - g*tau
            # 飞行总时长解析值 T=2*vy_f/g：最后一步截到 T，使落回点恰好在弧口
            #（by=R、vy=-vy_f 精确成立，不留一步过冲的能量断层）。
            tau_end = 2 * vy_f / G
            apex_t = None
            tau = 0.0
            while True:
                tau = min(tau + DT, tau_end)
                t += DT
                vy_now = vy_f - G * tau
                bx = bx_exit + vx_f * tau
                by = R + vy_f * tau - 0.5 * G * tau * tau
                S = S_exit + V * tau
                if apex_t is None and vy_now <= 0:
                    apex_t = t
                    events["t_apex"] = t
                    events["apex_y"] = by
                samples.append(dict(t=t, bx=bx, by=by, vx=vx_f, vy=vy_now, S=S, V=V, phase=5))
                if tau >= tau_end:
                    break
            events["t_reentry"] = t
            events["vy_reentry"] = vy_now
            # 回落弧口：phi=90°，phidot=vy/R（负）
            phi, phidot = math.pi / 2, vy_now / R
            continue
        # 回到底部：分离
        if exited or turn_t is not None:
            if phi <= 0 and phidot < 0:
                vx_sep = V + R * phidot
                events["t_sep"] = t
                events["vx_final"] = vx_sep
                events["V_final"] = V
                break
    # ---- 阶段 D：分离后各自匀速 0.9 s（含末段定格回看）----
    vx_f, V_f = events["vx_final"], events["V_final"]
    t_end = t + 0.9
    while t < t_end:
        bx += vx_f * DT
        S += V_f * DT
        t += DT
        samples.append(dict(t=t, bx=bx, by=0.0, vx=vx_f, vy=0.0, S=S, V=V_f, phase=6))
    events["t_end"] = t
    events["has_exit"] = exited
    return samples, events

def check_case(v0, m, M, R):
    s, ev = simulate(v0, m, M, R)
    errs = []
    # 1. 动量守恒：全程 m*vx + M*V == m*v0（弧面段与分离段；抛体段 vx=V 亦然）
    p0 = m * v0
    max_dp = max(abs(m * x["vx"] + M * x["V"] - p0) for x in s)
    errs.append(("动量守恒最大偏差 (kg·m/s)", max_dp, 1e-6))
    # 2. 能量守恒：弧面/分离段 E == 0.5*m*v0^2（抛体段同样守恒）
    E0 = 0.5 * m * v0 * v0
    def energy(x):
        return 0.5*m*(x["vx"]**2 + x["vy"]**2) + 0.5*M*x["V"]**2 + m*G*x["by"]
    max_dE = max(abs(energy(x) - E0) for x in s if x["phase"] != 0)
    errs.append(("能量守恒最大偏差 (J)", max_dE, 2e-2))
    # 3. 轨迹连续：相邻采样球心位移 < 0.01 m
    max_jump = max(math.hypot(s[i+1]["bx"]-s[i]["bx"], s[i+1]["by"]-s[i]["by"])
                   for i in range(len(s)-1))
    errs.append(("相邻采样最大跳变 (m)", max_jump, 0.01))
    # 4. 锚点
    anchors = []
    if not ev["has_exit"]:
        anchors.append(("最高点共速 (m/s)", ev["V_turn"], m*v0/(m+M), 0.01))
        anchors.append(("最高点高度 h_max (m)", ev["h_max"],
                        v0*v0/(2*G)*M/(m+M), 0.01))
    else:
        anchors.append(("飞出水平共速 (m/s)", ev["V_exit"], m*v0/(m+M), 0.01))
        anchors.append(("离口竖直速度 (m/s)", ev["vy_exit"],
                        math.sqrt(max(0.0, v0*v0 - (m*v0/(m+M))**2
                                      - M/m*(m*v0/(m+M))**2 - 2*G*R)), 0.05))
        # 落回时相对水平位移应为零：球 x 与弧口 x 之差
        re = [x for x in s if abs(x["t"] - ev["t_reentry"]) < DT][0]
        mouth_x = re["S"] + R
        anchors.append(("落回弧口水平偏差 (m)", abs(re["bx"] - mouth_x), 0.0, 0.01))
    anchors.append(("末态小球速度 (m/s)", ev["vx_final"], (m-M)/(m+M)*v0, 0.02))
    anchors.append(("末态滑块速度 (m/s)", ev["V_final"], 2*m/(m+M)*v0, 0.02))
    return s, ev, errs, anchors

def main():
    cases = [(4.0, 1.0, 3.0, 1.0), (8.0, 1.0, 3.0, 1.0),
             (8.0, 1.0, 2.0, 1.0), (5.0, 1.0, 3.0, 1.0),
             (8.0, 2.0, 3.0, 1.5), (3.0, 0.5, 5.0, 1.0),
             (10.0, 1.0, 3.0, 0.5)]
    all_ok = True
    for (v0, m, M, R) in cases:
        s, ev, errs, anchors = check_case(v0, m, M, R)
        print(f"== v0={v0} m={m} M={M} R={R}  离口={ev['has_exit']}  总时长={ev['t_end']:.2f}s  采样={len(s)}")
        for name, val, tol in errs:
            ok = val <= tol
            all_ok &= ok
            print(f"   [{'通过' if ok else '失败'}] {name}: {val:.2e} (允差 {tol:g})")
        for name, val, expect, tol in anchors:
            ok = abs(val - expect) <= tol
            all_ok &= ok
            print(f"   [{'通过' if ok else '失败'}] {name}: {val:.4f} (期望 {expect:.4f}, 允差 {tol:g})")
    print("全部通过" if all_ok else "存在失败")
    return 0 if all_ok else 1

if __name__ == "__main__":
    sys.exit(main())
