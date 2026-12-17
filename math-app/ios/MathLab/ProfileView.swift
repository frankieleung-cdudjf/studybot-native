import SwiftUI
import UIKit

/// 我的 Tab：收藏 / 错题 / 3D 设置 / JSON 进度导出导入
struct ProfileView: View {
    @EnvironmentObject private var store: DataStore
    @State private var importText = ""
    @State private var message: String? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                favoritesSection
                wrongSection
                settingsSection
                backupSection
                aboutSection
            }
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("我的")
        .navigationBarTitleDisplayMode(.inline)
        .alert("提示", isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } })) {
            Button("好", role: .cancel) { message = nil }
        } message: {
            Text(message ?? "")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("数境MathX").font(.title2.bold()).foregroundStyle(.white)
            Text("已答 \(store.answeredCount) 题 · 答对 \(store.correctCount) 题 · 收藏 \(store.favoriteModels.count + store.favoriteCheckpoints.count + store.favoriteFormulas.count) 项")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.88))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.heroGradient,
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.violet.opacity(0.35), radius: 16, x: 0, y: 8)
    }

    @ViewBuilder
    private var favoritesSection: some View {
        let models = Catalog.models.filter { store.favoriteModels.contains($0.id) }
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "收藏的模型")
            if models.isEmpty {
                Text("在模型详情页点星标即可收藏。")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .mathCard()
            } else {
                ForEach(models) { model in
                    NavigationLink(value: model) {
                        ModelCard(model: model, isFavorite: true)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
    }

    @ViewBuilder
    private var wrongSection: some View {
        let wrong = MathDataStore.questions.filter { store.wrongQuestions.contains($0.id) }
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "错题本", subtitle: "答对后自动移出")
            if wrong.isEmpty {
                Text("暂无错题，继续保持。")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .mathCard()
            } else {
                ForEach(wrong) { question in
                    VStack(alignment: .leading, spacing: 6) {
                        TagChip(text: question.category, tint: Theme.amber)
                        MathText(text: question.stem, size: 16)
                    }
                    .mathCard()
                }
            }
        }
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("3D 显示设置", systemImage: "cube.transparent")
                .font(.headline)
                .foregroundStyle(Theme.violet)
            Toggle("默认显示标注", isOn: $store.showLabels)
                .tint(Theme.violet)
            Toggle("默认显示坐标轴", isOn: $store.showAxes)
                .tint(Theme.violet)
            HStack {
                Text("外观")
                Spacer()
                Picker("外观", selection: $store.appearance) {
                    Text("跟随系统").tag("system")
                    Text("浅色").tag("light")
                    Text("深色").tag("dark")
                }
                .pickerStyle(.segmented)
                .frame(width: 240)
            }
            Toggle("高画质（MSAA 4x · 阴影 2048）", isOn: $store.highQuality)
                .tint(Theme.violet)
            HStack {
                Text("帧率上限")
                Spacer()
                Picker("帧率上限", selection: $store.fpsCap) {
                    Text("30 fps").tag(30)
                    Text("60 fps").tag(60)
                }
                .pickerStyle(.segmented)
                .frame(width: 220)
            }
            Text("均衡档默认：60fps 封顶、MSAA 2x、阴影 1024；高画质 MSAA 4x、阴影 2048，仍封顶 60fps 防发热。全屏发热时可降到 30 fps。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .mathCard()
    }

    private var backupSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("进度备份（JSON）", systemImage: "arrow.up.arrow.down.circle")
                .font(.headline)
                .foregroundStyle(Theme.violet)
            Text("导出收藏、错题与答题记录；导入按合并规则（集合取并集、计数取较大者），不含任何账号信息。")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button {
                UIPasteboard.general.string = store.exportJSON()
                message = "备份 JSON 已复制到剪贴板。"
            } label: {
                Label("导出并复制 JSON", systemImage: "doc.on.doc")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(PressableStyle())
            .background(Theme.violet.opacity(0.12), in: Capsule())
            .foregroundStyle(Theme.violet)
            TextEditor(text: $importText)
                .frame(minHeight: 90)
                .font(.caption.monospaced())
                .padding(8)
                .background(Theme.violet.opacity(0.06),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(alignment: .topLeading) {
                    if importText.isEmpty {
                        Text("在此粘贴备份 JSON 后点导入")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(14)
                            .allowsHitTesting(false)
                    }
                }
            Button {
                if let error = store.importJSON(importText) {
                    message = error
                } else {
                    importText = ""
                    message = "导入合并完成。"
                }
            } label: {
                Label("导入合并", systemImage: "square.and.arrow.down")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Theme.heroGradient, in: Capsule())
            }
            .buttonStyle(PressableStyle())
            .disabled(importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .mathCard()
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("关于", systemImage: "info.circle")
                .font(.headline)
                .foregroundStyle(Theme.violet)
            Text("数境MathX · 高中数学独立专项（与化境ChemX 同系）。函数、圆锥曲线、立体几何真 3D 模型，参数滑杆实时变形；向量只用课本工具（坐标、数量积、投影）。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("版本 1.0.0 · com.tifen.math")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .mathCard()
    }
}
