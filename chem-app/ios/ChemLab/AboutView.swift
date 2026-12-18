import SwiftUI

/// 关于页：化境ChemX
struct AboutView: View {
    @EnvironmentObject private var store: DataStore

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                hero.staggered(0)
                statsCard.staggered(1)
                featuresCard.staggered(2)
                Text("化境ChemX · 版本 \(version)\n为高中化学而作：查化合物、做实验、背方程式、算摩尔质量，一境之内，皆可抵达。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .staggered(3)
            }
            .readableContentWidth()
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var hero: some View {
        VStack(spacing: 14) {
            Image("LaunchLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 108, height: 108)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(color: Color.orange.opacity(0.45), radius: 18, x: 0, y: 9)
            Text("化境ChemX")
                .font(.title.bold())
            Text("高中化学专项手册")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .chemCard()
    }

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("内容规模", systemImage: chemSymbol("books.vertical"))
                .font(.headline)
                .foregroundStyle(Theme.teal)
            statRow("化合物", store.data.compounds.count)
            statRow("实验方法", store.data.experiments.count)
            statRow("反应方程式", store.data.reactions.count)
            statRow("计算公式", store.data.formulas.count)
            statRow("元素", store.elements.count)
            statRow("知识点考点",
                    store.data.knowledge.reduce(0) { $0 + $1.points.count })
            statRow("我的收藏", store.favoriteCount)
        }
        .chemCard()
    }

    private func statRow(_ label: String, _ value: Int) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text("\(value)").fontWeight(.bold).foregroundStyle(Theme.teal)
        }
        .font(.body)
        .frame(minHeight: 36)
    }

    private var featuresCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("功能一览", systemImage: "sparkles")
                .font(.headline)
                .foregroundStyle(Theme.teal)
            featureRow(chemSymbol("flask.fill"), "化合物查询", "分类筛选、搜索、详情与收藏")
            featureRow("testtube.2", "实验方法", "目的、原理、步骤、误差与安全")
            featureRow("arrow.left.arrow.right", "反应方程式", "无机/有机与类型双筛选")
            featureRow(chemSymbol("scalemass.fill"), "摩尔质量计算", "括号与结晶水化学式解析")
            featureRow("square.grid.3x3.fill", "元素周期表", "118 元素、镧锕系、电子排布")
            featureRow("function", "计算公式", "表达式、变量、备注与例题")
            featureRow(chemSymbol("book.pages.fill"), "知识点手册", "必修与选必三级展开")
            featureRow("star.fill", "我的收藏", "四类收藏，重启不丢失")
        }
        .chemCard()
    }

    private func featureRow(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Theme.heroGradient,
                            in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(subtitle).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .frame(minHeight: 44)
    }
}
