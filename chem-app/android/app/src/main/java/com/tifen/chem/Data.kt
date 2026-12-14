package com.tifen.chem

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import org.json.JSONArray
import org.json.JSONObject

data class Compound(
    val id: String, val name: String, val formula: String, val english: String,
    val category: String, val molarMass: Double, val appearance: String,
    val properties: String, val uses: String, val hazards: String,
    val examPoints: List<String>, val relatedReactions: List<String>
)

data class Experiment(
    val id: String, val name: String, val category: String, val level: Int,
    val purpose: String, val principle: String, val apparatus: List<String>,
    val steps: List<String>, val phenomena: String, val conclusion: String,
    val errors: String, val safety: String, val examPoints: List<String>
)

data class Reaction(
    val id: String, val category: String, val type: String, val equation: String,
    val condition: String, val description: String, val examPoints: List<String>
)

data class ChemFormula(
    val id: String, val category: String, val name: String, val expression: String,
    val variables: List<String>, val note: String, val example: String
)

data class ChemElement(
    val z: Int, val symbol: String, val name: String, val english: String,
    val mass: Double, val group: Int, val period: Int, val category: String,
    val electronConfig: String, val properties: String
)

data class KnowledgePoint(val name: String, val summary: String, val keyPoints: List<String>)
data class KnowledgeChapter(val book: String, val chapter: String, val points: List<KnowledgePoint>)

object ChemData {
    var compounds: List<Compound> = emptyList()
    var experiments: List<Experiment> = emptyList()
    var reactions: List<Reaction> = emptyList()
    var formulas: List<ChemFormula> = emptyList()
    var elements: List<ChemElement> = emptyList()
    var knowledge: List<KnowledgeChapter> = emptyList()
    var loaded by mutableStateOf(false)

    fun load(context: Context) {
        if (loaded) return
        try {
            val text = context.assets.open("chem-data.json").bufferedReader().use { it.readText() }
            val root = JSONObject(text)
            compounds = root.optJSONArray("compounds").mapObjects { o ->
                Compound(
                    o.s("id"), o.s("name"), o.s("formula"), o.s("english"), o.s("category"),
                    o.optDouble("molarMass", 0.0), o.s("appearance"), o.s("properties"),
                    o.s("uses"), o.s("hazards"), o.strList("examPoints"), o.strList("relatedReactions")
                )
            }
            experiments = root.optJSONArray("experiments").mapObjects { o ->
                Experiment(
                    o.s("id"), o.s("name"), o.s("category"), o.optInt("level", 1),
                    o.s("purpose"), o.s("principle"), o.strList("apparatus"), o.strList("steps"),
                    o.s("phenomena"), o.s("conclusion"), o.s("errors"), o.s("safety"),
                    o.strList("examPoints")
                )
            }
            reactions = root.optJSONArray("reactions").mapObjects { o ->
                Reaction(
                    o.s("id"), o.s("category"), o.s("type"), o.s("equation"),
                    o.s("condition"), o.s("description"), o.strList("examPoints")
                )
            }
            formulas = root.optJSONArray("formulas").mapObjects { o ->
                ChemFormula(
                    o.s("id"), o.s("category"), o.s("name"), o.s("expression"),
                    o.strList("variables"), o.s("note"), o.s("example")
                )
            }
            elements = root.optJSONArray("elements").mapObjects { o ->
                ChemElement(
                    o.optInt("z", 0), o.s("symbol"), o.s("name"), o.s("english"),
                    o.optDouble("mass", 0.0), o.optInt("group", 0), o.optInt("period", 0),
                    o.s("category"), o.s("electronConfig"), o.s("properties")
                )
            }.sortedBy { it.z }
            knowledge = root.optJSONArray("knowledge").mapObjects { o ->
                KnowledgeChapter(
                    o.s("book"), o.s("chapter"),
                    o.optJSONArray("points").mapObjects { p ->
                        KnowledgePoint(p.s("name"), p.s("summary"), p.strList("keyPoints"))
                    }
                )
            }
        } catch (e: Exception) {
            // 数据文件缺失/损坏时保持空表，界面显示空状态，不闪退
        }
        loaded = true
    }

    /** 元素相对原子质量表：优先 assets 数据，缺失时用内置常用元素兜底（保证计算器可用）。 */
    fun elementMasses(): Map<String, Double> {
        val fromData = elements.filter { it.symbol.isNotBlank() && it.mass > 0 }
            .associate { it.symbol to it.mass }
        return if (fromData.size >= 20) fromData else FALLBACK_MASSES + fromData
    }

    fun elementNames(): Map<String, String> =
        elements.filter { it.symbol.isNotBlank() }.associate { it.symbol to it.name }
}

private fun JSONObject.s(key: String): String = optString(key, "").trim()

private fun JSONObject.strList(key: String): List<String> {
    val arr = optJSONArray(key) ?: return emptyList()
    return (0 until arr.length()).mapNotNull { i ->
        arr.optString(i, "").trim().takeIf { it.isNotEmpty() }
    }
}

private fun <T> JSONArray?.mapObjects(transform: (JSONObject) -> T): List<T> {
    if (this == null) return emptyList()
    val out = ArrayList<T>(length())
    for (i in 0 until length()) {
        val o = optJSONObject(i) ?: continue
        out.add(transform(o))
    }
    return out
}

/** 常用元素相对原子质量（高考常用近似值），仅作数据缺失时兜底。 */
val FALLBACK_MASSES: Map<String, Double> = mapOf(
    "H" to 1.008, "He" to 4.003, "Li" to 6.94, "Be" to 9.012, "B" to 10.81,
    "C" to 12.011, "N" to 14.007, "O" to 15.999, "F" to 18.998, "Ne" to 20.180,
    "Na" to 22.990, "Mg" to 24.305, "Al" to 26.982, "Si" to 28.085, "P" to 30.974,
    "S" to 32.06, "Cl" to 35.45, "Ar" to 39.948, "K" to 39.098, "Ca" to 40.078,
    "Sc" to 44.956, "Ti" to 47.867, "V" to 50.942, "Cr" to 51.996, "Mn" to 54.938,
    "Fe" to 55.845, "Co" to 58.933, "Ni" to 58.693, "Cu" to 63.546, "Zn" to 65.38,
    "Ga" to 69.723, "Ge" to 72.630, "As" to 74.922, "Se" to 78.971, "Br" to 79.904,
    "Kr" to 83.798, "Rb" to 85.468, "Sr" to 87.62, "Y" to 88.906, "Zr" to 91.224,
    "Nb" to 92.906, "Mo" to 95.95, "Tc" to 98.0, "Ru" to 101.07, "Rh" to 102.91,
    "Pd" to 106.42, "Ag" to 107.868, "Cd" to 112.414, "In" to 114.818, "Sn" to 118.710,
    "Sb" to 121.760, "Te" to 127.60, "I" to 126.904, "Xe" to 131.293, "Cs" to 132.905,
    "Ba" to 137.327, "La" to 138.905, "Ce" to 140.116, "Pt" to 195.084, "Au" to 196.967,
    "Hg" to 200.592, "Pb" to 207.2, "Bi" to 208.980, "U" to 238.029
)

/** 收藏：四类（化合物/实验/方程式/公式），SharedPreferences 持久化。 */
object Favorites {
    private const val PREFS = "chem_favorites"
    var compounds by mutableStateOf<Set<String>>(emptySet()); private set
    var experiments by mutableStateOf<Set<String>>(emptySet()); private set
    var reactions by mutableStateOf<Set<String>>(emptySet()); private set
    var formulas by mutableStateOf<Set<String>>(emptySet()); private set
    private var appContext: Context? = null

    fun init(context: Context) {
        appContext = context.applicationContext
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        compounds = prefs.getStringSet("compounds", emptySet())?.toSet() ?: emptySet()
        experiments = prefs.getStringSet("experiments", emptySet())?.toSet() ?: emptySet()
        reactions = prefs.getStringSet("reactions", emptySet())?.toSet() ?: emptySet()
        formulas = prefs.getStringSet("formulas", emptySet())?.toSet() ?: emptySet()
    }

    private fun persist(key: String, value: Set<String>) {
        appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            ?.edit()?.putStringSet(key, value)?.apply()
    }

    private fun toggle(set: Set<String>, id: String): Set<String> =
        if (id in set) set - id else set + id

    fun toggleCompound(id: String) { compounds = toggle(compounds, id); persist("compounds", compounds) }
    fun toggleExperiment(id: String) { experiments = toggle(experiments, id); persist("experiments", experiments) }
    fun toggleReaction(id: String) { reactions = toggle(reactions, id); persist("reactions", reactions) }
    fun toggleFormula(id: String) { formulas = toggle(formulas, id); persist("formulas", formulas) }

    fun totalCount(): Int = compounds.size + experiments.size + reactions.size + formulas.size
}

/** 化学式下标排版：字母/右括号后的数字转下标，如 H2O→H₂O、Ca(OH)2→Ca(OH)₂；计量数（空格后）保持原样。 */
fun subFormula(text: String): String {
    val subs = "₀₁₂₃₄₅₆₇₈₉"
    val sb = StringBuilder()
    var prev: Char? = null
    for (ch in text) {
        if (ch.isDigit() && prev != null && (prev.isLetter() || prev == ')' || prev == ']' || prev in subs)) {
            sb.append(subs[ch - '0'])
        } else {
            sb.append(ch)
        }
        prev = sb.last()
    }
    return sb.toString()
}
