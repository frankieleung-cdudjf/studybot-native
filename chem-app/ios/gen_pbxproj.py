#!/usr/bin/env python3
"""Generate chem-app/ios/ChemLab.xcodeproj (Xcode 16, iOS 16, SwiftUI).

化境ChemX 独立工程，做法与仓库 ios/gen_pbxproj.py 一致：
确定性 UUID（key 的 sha1）、经典 group（不用 synchronised groups）。
同时生成共享 scheme（xcshareddata/xcschemes/ChemLab.xcscheme），
保证 CI 上 xcodebuild -scheme ChemLab 可用。

数据文件 ChemLab/Resources/chem-data.json 为 chem-app/shared/chem-data.json
的副本（主线合入前同步），作为 flat bundle resource 打包。
真 3D PBR 贴图目录 ChemLab/Resources/Textures3D/ 以文件夹引用打包
（整目录拷入 Bundle/Textures3D/，命名约定见该目录 README.txt；
贴图缺失时材质回退纯色，不崩溃）。
真 3D OBJ 模型目录 ChemLab/Resources/Models3D/ 同样以文件夹引用打包
（20 件 .obj + materials.mtl，整目录拷入 Bundle/Models3D/；
模型缺失时仪器回退程序化建模，不崩溃）。
"""
import hashlib
import os
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))  # chem-app/ios/
APP = os.path.join(ROOT, "ChemLab")
RES = os.path.join(APP, "Resources")

SWIFT_FILES = [
    "ChemLabApp.swift", "RootView.swift", "Models.swift", "DataStore.swift",
    "Elements.swift", "FormulaParser.swift", "Theme.swift", "HomeView.swift",
    "CompoundsView.swift", "ExperimentsView.swift", "ReactionsView.swift", "FormulasView.swift",
    "CalculatorView.swift", "PeriodicTableView.swift", "AtomHallView.swift", "AtomStage3D.swift",
    "KnowledgeView.swift", "FavoritesView.swift", "AboutView.swift", "PeriodicSkyline3D.swift",
    "Molecule3D.swift", "Experiment3D.swift", "VirtualLab.swift", "True3DEngine.swift",
    "Apparatus3D.swift", "ObjModels3D.swift", "SceneControllers3D.swift", "SceneAssembly.swift",
    "DiveCamera.swift", "DiyLab.swift", "DiyBench3D.swift", "ExamAnalysis.swift", "ChemCalculators.swift",
    "ChemCalculatorsExtra.swift", "CalculatorToolsView.swift", "ChemEquations.swift", "TopicsView.swift",
    "SubstanceCenter.swift", "SubstanceStructure3D.swift", "Questions.swift", "IonicEquations.swift", "SettingsProgress.swift",
    "ProcessAnalysis.swift", "Industrial.swift", "Industrial3D.swift",
    "StepAnimationEngine.swift", "StepAnimationAutomation.swift",
    "StepAnimationActions.swift", "StepAnimationPlayer.swift",
]
RESOURCE_FILES = ["chem-data.json", "calc-topics.json"]  # 位于 ChemLab/Resources/
# 题库/工业数据文件由并行 lane 产出（industrial.json 为工业专区主题+流程题库）：合并带入 Resources 后重跑本脚本即自动注册打包；
# 文件缺失时不注册（App 内置精选例题兜底），不阻断工程生成。
OPTIONAL_RESOURCE_FILES = ["chem-questions.json", "industrial.json",
                           "diy-lab.json", "exam-analysis.json",
                           "substance-examples.json",
                           "step-choreography.json",
                           "substance-structures.json"]
RESOURCE_FILES = RESOURCE_FILES + [
    f for f in OPTIONAL_RESOURCE_FILES
    if os.path.exists(os.path.join(RES, f))
]
TEXTURES_DIR = "Textures3D"  # ChemLab/Resources/Textures3D/ 文件夹引用（PBR 贴图）
MODELS_DIR = "Models3D"  # ChemLab/Resources/Models3D/ 文件夹引用（OBJ 模型）


def uid(key: str) -> str:
    return hashlib.sha1(("chemlab:" + key).encode()).hexdigest()[:24].upper()


P_PROJECT = uid("project")
P_MAIN_GROUP = uid("group:main")
P_PRODUCTS = uid("group:products")
P_APP_GROUP = uid("group:app")
P_RES_GROUP = uid("group:res")
P_TARGET = uid("target:ChemLab")
P_APP_REF = uid("ref:app-product")
P_SOURCES = uid("phase:sources")
P_RESOURCES = uid("phase:resources")
P_FRAMEWORKS = uid("phase:frameworks")
P_PROJ_LIST = uid("cfglist:project")
P_TGT_LIST = uid("cfglist:target")
P_PROJ_DEBUG = uid("cfg:project:Debug")
P_PROJ_RELEASE = uid("cfg:project:Release")
P_TGT_DEBUG = uid("cfg:target:Debug")
P_TGT_RELEASE = uid("cfg:target:Release")

swift_refs = {f: uid("ref:swift:" + f) for f in SWIFT_FILES}
swift_builds = {f: uid("build:swift:" + f) for f in SWIFT_FILES}
res_refs = {f: uid("ref:res:" + f) for f in RESOURCE_FILES}
res_builds = {f: uid("build:res:" + f) for f in RESOURCE_FILES}

P_TEXTURES = uid("ref:Textures3D")
P_TEXTURES_BUILD = uid("build:Textures3D")
P_MODELS = uid("ref:Models3D")
P_MODELS_BUILD = uid("build:Models3D")
P_INFO = uid("ref:Info.plist")
P_ASSETS = uid("ref:Assets.xcassets")
P_ASSETS_BUILD = uid("build:Assets.xcassets")
P_LAUNCH = uid("ref:LaunchScreen.storyboard")
P_LAUNCH_BUILD = uid("build:LaunchScreen.storyboard")

# sanity: every referenced file must exist on disk
missing = []
for f in SWIFT_FILES:
    if not os.path.exists(os.path.join(APP, f)):
        missing.append(f)
for f in RESOURCE_FILES:
    if not os.path.exists(os.path.join(RES, f)):
        missing.append("Resources/" + f)
for f in ["Info.plist", "LaunchScreen.storyboard"]:
    if not os.path.exists(os.path.join(APP, f)):
        missing.append(f)
if not os.path.isdir(os.path.join(APP, "Assets.xcassets")):
    missing.append("Assets.xcassets")
if not os.path.isdir(os.path.join(RES, TEXTURES_DIR)):
    missing.append("Resources/" + TEXTURES_DIR)
if not os.path.isdir(os.path.join(RES, MODELS_DIR)):
    missing.append("Resources/" + MODELS_DIR)
if missing:
    print("MISSING:", missing)
    sys.exit(1)


def fileref(rid, name, path, ftype):
    return (f"\t\t{rid} = {{isa = PBXFileReference; lastKnownFileType = {ftype}; "
            f"name = {name}; path = {path}; sourceTree = \"<group>\"; }};\n")


def buildfile(bid, rid):
    return f"\t\t{bid} = {{isa = PBXBuildFile; fileRef = {rid}; }};\n"


out = []
out.append("// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {\n\t};\n"
           "\tobjectVersion = 56;\n\tobjects = {\n")

# PBXBuildFile
for f in SWIFT_FILES:
    out.append(buildfile(swift_builds[f], swift_refs[f]))
for f in RESOURCE_FILES:
    out.append(buildfile(res_builds[f], res_refs[f]))
out.append(buildfile(P_ASSETS_BUILD, P_ASSETS))
out.append(buildfile(P_TEXTURES_BUILD, P_TEXTURES))
out.append(buildfile(P_MODELS_BUILD, P_MODELS))
out.append(buildfile(P_LAUNCH_BUILD, P_LAUNCH))

# PBXFileReference
for f in SWIFT_FILES:
    out.append(fileref(swift_refs[f], f, f, "sourcecode.swift"))
for f in RESOURCE_FILES:
    out.append(fileref(res_refs[f], f, f, "text.json"))
out.append(fileref(P_INFO, "Info.plist", "Info.plist", "text.plist.xml"))
out.append(fileref(P_LAUNCH, "LaunchScreen.storyboard",
                   "LaunchScreen.storyboard", "file.storyboard"))
out.append(f"\t\t{P_ASSETS} = {{isa = PBXFileReference; "
           f"lastKnownFileType = folder.assetcatalog; name = Assets.xcassets; "
           f"path = Assets.xcassets; sourceTree = \"<group>\"; }};\n")
out.append(f"\t\t{P_TEXTURES} = {{isa = PBXFileReference; "
           f"lastKnownFileType = folder; name = {TEXTURES_DIR}; "
           f"path = {TEXTURES_DIR}; sourceTree = \"<group>\"; }};\n")
out.append(f"\t\t{P_MODELS} = {{isa = PBXFileReference; "
           f"lastKnownFileType = folder; name = {MODELS_DIR}; "
           f"path = {MODELS_DIR}; sourceTree = \"<group>\"; }};\n")
out.append(f"\t\t{P_APP_REF} = {{isa = PBXFileReference; "
           f"explicitFileType = wrapper.application; includeInIndex = 0; "
           f"path = ChemLab.app; sourceTree = BUILT_PRODUCTS_DIR; }};\n")

# PBXFrameworksBuildPhase (empty)
out.append(f"""\t\t{P_FRAMEWORKS} = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
""")

# PBXGroup
app_children = ",\n".join(
    [f"\t\t\t\t{swift_refs[f]}" for f in SWIFT_FILES]
    + [f"\t\t\t\t{P_INFO}", f"\t\t\t\t{P_LAUNCH}",
       f"\t\t\t\t{P_ASSETS}", f"\t\t\t\t{P_RES_GROUP}"]
)
res_children = ",\n".join([f"\t\t\t\t{res_refs[f]}" for f in RESOURCE_FILES]
                           + [f"\t\t\t\t{P_TEXTURES}", f"\t\t\t\t{P_MODELS}"])
out.append(f"""\t\t{P_MAIN_GROUP} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{P_APP_GROUP},
\t\t\t\t{P_PRODUCTS},
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{P_PRODUCTS} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{P_APP_REF},
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{P_APP_GROUP} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{app_children},
\t\t\t);
\t\t\tname = ChemLab;
\t\t\tpath = ChemLab;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{P_RES_GROUP} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{res_children},
\t\t\t);
\t\t\tname = Resources;
\t\t\tpath = Resources;
\t\t\tsourceTree = "<group>";
\t\t}};
""")

# PBXNativeTarget
out.append(f"""\t\t{P_TARGET} = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {P_TGT_LIST};
\t\t\tbuildPhases = (
\t\t\t\t{P_SOURCES},
\t\t\t\t{P_FRAMEWORKS},
\t\t\t\t{P_RESOURCES},
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = ChemLab;
\t\t\tproductName = ChemLab;
\t\t\tproductReference = {P_APP_REF};
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
""")

# PBXProject
out.append(f"""\t\t{P_PROJECT} = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastUpgradeCheck = 1600;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{P_TARGET} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {P_PROJ_LIST};
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = zh-Hans;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\tzh-Hans,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {P_MAIN_GROUP};
\t\t\tproductRefGroup = {P_PRODUCTS};
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{P_TARGET},
\t\t\t);
\t\t}};
""")

# PBXResourcesBuildPhase
res_files = ",\n".join(
    [f"\t\t\t\t{res_builds[f]}" for f in RESOURCE_FILES]
    + [f"\t\t\t\t{P_TEXTURES_BUILD}", f"\t\t\t\t{P_MODELS_BUILD}",
       f"\t\t\t\t{P_ASSETS_BUILD}",
       f"\t\t\t\t{P_LAUNCH_BUILD}"]
)
out.append(f"""\t\t{P_RESOURCES} = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{res_files},
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
""")

# PBXSourcesBuildPhase
src_files = ",\n".join(f"\t\t\t\t{swift_builds[f]}" for f in SWIFT_FILES)
out.append(f"""\t\t{P_SOURCES} = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{src_files},
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
""")


def xcconfig(cid, name, settings):
    lines = "\n".join(f"\t\t\t\t{k} = {v};" for k, v in settings.items())
    return f"""\t\t{cid} = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{lines}
\t\t\t}};
\t\t\tname = {name};
\t\t}};
"""


proj_common = {
    "ALWAYS_SEARCH_USER_PATHS": "NO",
    "CLANG_ANALYZER_NONNULL": "YES",
    "CLANG_CXX_LANGUAGE_STANDARD": '"gnu++20"',
    "CLANG_ENABLE_MODULES": "YES",
    "CLANG_ENABLE_OBJC_ARC": "YES",
    "CLANG_WARN_DOCUMENTATION_COMMENTS": "YES",
    "COPY_PHASE_STRIP": "NO",
    "CURRENT_PROJECT_VERSION": "8",
    "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym",
    "GCC_C_LANGUAGE_STANDARD": "gnu17",
    "IPHONEOS_DEPLOYMENT_TARGET": "16.0",
    "LOCALIZATION_PREFS": '""',
    "MARKETING_VERSION": "1.6.1",
    "PRODUCT_BUNDLE_IDENTIFIER": "com.tifen.chem",
    "PRODUCT_NAME": '"$(TARGET_NAME)"',
    "SWIFT_EMBED_LIBRARIES_WITH_INSTALL": "YES",
    "SWIFT_VERSION": "5.0",
    "TARGETED_DEVICE_FAMILY": '"1,2"',
}
proj_debug = dict(proj_common)
proj_debug.update({"DEBUG_INFORMATION_FORMAT": "dwarf", "ENABLE_TESTABILITY": "YES",
                   "GCC_PREPROCESSOR_DEFINITIONS": '("DEBUG=1", "$(inherited)")',
                   "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG",
                   "SWIFT_OPTIMIZATION_LEVEL": "-Onone"})
proj_release = dict(proj_common)
proj_release.update({"COPY_PHASE_STRIP": "YES", "SWIFT_OPTIMIZATION_LEVEL": "-O"})

tgt_common = {
    "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
    "CODE_SIGN_STYLE": "Automatic",
    "INFOPLIST_FILE": "ChemLab/Info.plist",
    "IPHONEOS_DEPLOYMENT_TARGET": "16.0",
    "LD_RUNPATH_SEARCH_PATHS": '("$(inherited)", "@executable_path/Frameworks")',
    "MARKETING_VERSION": "1.6.1",
    "CURRENT_PROJECT_VERSION": "8",
    "PRODUCT_BUNDLE_IDENTIFIER": "com.tifen.chem",
    "PRODUCT_NAME": '"$(TARGET_NAME)"',
    "SDKROOT": "iphoneos",
    # Mac Catalyst 同源（线D）：iOS 最低 16.0（iPad 第9代 16.6.1 可装），
    # Mac 最低仍 macOS 15.0 不随 iOS 下降（不扩大 Mac 兼容面、不改坏 Catalyst）；不派生 bundle id，
    # 与 iOS 同 com.tifen.chem；关闭 Designed for iPad 避免双入口混淆
    "SUPPORTS_MACCATALYST": "YES",
    "SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD": "NO",
    "DERIVE_MACCATALYST_PRODUCT_BUNDLE_IDENTIFIER": "NO",
    "MACOSX_DEPLOYMENT_TARGET": "15.0",
    "ENABLE_HARDENED_RUNTIME": "YES",
    "SWIFT_VERSION": "5.0",
    "TARGETED_DEVICE_FAMILY": '"1,2"',
}
tgt_debug = dict(tgt_common)
tgt_debug.update({"DEBUG_INFORMATION_FORMAT": "dwarf"})
tgt_release = dict(tgt_common)

out.append(xcconfig(P_PROJ_DEBUG, "Debug", proj_debug))
out.append(xcconfig(P_PROJ_RELEASE, "Release", proj_release))
out.append(xcconfig(P_TGT_DEBUG, "Debug", tgt_debug))
out.append(xcconfig(P_TGT_RELEASE, "Release", tgt_release))

out.append(f"""\t\t{P_PROJ_LIST} = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{P_PROJ_DEBUG},
\t\t\t\t{P_PROJ_RELEASE},
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{P_TGT_LIST} = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{P_TGT_DEBUG},
\t\t\t\t{P_TGT_RELEASE},
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
""")

out.append(f"""\t}};
\trootObject = {P_PROJECT};
}}
""")

proj_dir = os.path.join(ROOT, "ChemLab.xcodeproj")
os.makedirs(os.path.join(proj_dir, "xcshareddata", "xcschemes"), exist_ok=True)
dest = os.path.join(proj_dir, "project.pbxproj")
with open(dest, "w") as f:
    f.write("".join(out))
print("wrote", dest, os.path.getsize(dest), "bytes")

# 共享 scheme（BlueprintIdentifier 必须与 target UUID 一致）
scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1600"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{P_TARGET}"
               BuildableName = "ChemLab.app"
               BlueprintName = "ChemLab"
               ReferencedContainer = "container:ChemLab.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{P_TARGET}"
            BuildableName = "ChemLab.app"
            BlueprintName = "ChemLab"
            ReferencedContainer = "container:ChemLab.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{P_TARGET}"
            BuildableName = "ChemLab.app"
            BlueprintName = "ChemLab"
            ReferencedContainer = "container:ChemLab.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
scheme_dest = os.path.join(proj_dir, "xcshareddata", "xcschemes", "ChemLab.xcscheme")
with open(scheme_dest, "w") as f:
    f.write(scheme)
print("wrote", scheme_dest, os.path.getsize(scheme_dest), "bytes")
