#!/usr/bin/env python3
"""Generate ios/StudyBot.xcodeproj/project.pbxproj (Xcode 16, iOS 16, SwiftUI app).

Deterministic UUIDs (sha1 of the key), classic groups (no synchronised groups),
top-level JSON files as flat bundle resources, demo-packs/, papers-structured/
and mock-papers/ as folder references so Bundle subdirectory lookup keeps working.

注意（v9.2 Lane D 发现）：已提交的 project.pbxproj 含本脚本列表之外的手工引用
（DeviceAdapt.swift、MathFormula.swift、LiquidGlass.swift、LaunchScreen.storyboard），
直接重跑本脚本会把这些引用删掉。本次只手工增补了 MockMatching.swift 与 mock-papers，
重跑前必须先把手工引用并入 SWIFT_FILES / 顶层资源列表。
"""
import hashlib
import os
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))  # ios/
APP = os.path.join(ROOT, "StudyBot")
RES = os.path.join(APP, "Resources")

SWIFT_FILES = [
    "StudyBotApp.swift", "Models.swift", "Stores.swift", "ExprEval.swift",
    "HomeViews.swift", "ExerciseViews.swift", "SearchViews.swift",
    "DemoViews.swift", "PhysSimViews.swift", "TextbookBrowserProfileViews.swift",
    "MockMatching.swift", "PhotoSolveService.swift", "DeviceAdapt.swift",
    "LiquidGlass.swift", "MathFormula.swift", "CollectIngest.swift",
    "True3DViews.swift", "Backup.swift",
]
TOP_JSON = ["review-catalog.json", "papers-index.json", "formulas.json",
            "question-manifest.json", "vector-bank.json"]
FOLDER_REFS = ["demo-packs", "papers-structured", "mock-papers", "exercise-packs"]


def uid(key: str) -> str:
    return hashlib.sha1(key.encode()).hexdigest()[:24].upper()


# ---- ids ---------------------------------------------------------------
P_PROJECT = uid("project")
P_MAIN_GROUP = uid("group:main")
P_PRODUCTS = uid("group:products")
P_APP_GROUP = uid("group:app")
P_RES_GROUP = uid("group:res")
P_TARGET = uid("target:StudyBot")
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

swift_refs, swift_builds = {}, {}
for f in SWIFT_FILES:
    swift_refs[f] = uid("ref:swift:" + f)
    swift_builds[f] = uid("build:swift:" + f)
top_refs, top_builds = {}, {}
for f in TOP_JSON:
    top_refs[f] = uid("ref:json:" + f)
    top_builds[f] = uid("build:json:" + f)
folder_refs, folder_builds = {}, {}
for f in FOLDER_REFS:
    folder_refs[f] = uid("ref:folder:" + f)
    folder_builds[f] = uid("build:folder:" + f)

P_INFO = uid("ref:Info.plist")
P_INFO_BUILD = uid("build:Info.plist")  # not in a phase; Info.plist is referenced by build setting
P_ASSETS = uid("ref:Assets.xcassets")
P_ASSETS_BUILD = uid("build:Assets.xcassets")

# sanity: every referenced file must exist on disk
missing = []
for f in SWIFT_FILES:
    if not os.path.exists(os.path.join(APP, f)):
        missing.append(f)
for f in TOP_JSON:
    if not os.path.exists(os.path.join(RES, f)):
        missing.append("Resources/" + f)
for d in FOLDER_REFS:
    if not os.path.isdir(os.path.join(RES, d)):
        missing.append("Resources/" + d)
for f in ["Info.plist"]:
    if not os.path.exists(os.path.join(APP, f)):
        missing.append(f)
if not os.path.isdir(os.path.join(APP, "Assets.xcassets")):
    missing.append("Assets.xcassets")
if missing:
    print("MISSING:", missing)
    sys.exit(1)


def fileref(rid, name, path, ftype):
    return f"\t\t{rid} = {{isa = PBXFileReference; lastKnownFileType = {ftype}; name = {name}; path = {path}; sourceTree = \"<group>\"; }};\n"


def buildfile(bid, rid):
    return f"\t\t{bid} = {{isa = PBXBuildFile; fileRef = {rid}; }};\n"


out = []
out.append("// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {\n\t};\n\tobjectVersion = 56;\n\tobjects = {\n")

# PBXBuildFile
for f in SWIFT_FILES:
    out.append(buildfile(swift_builds[f], swift_refs[f]))
for f in TOP_JSON:
    out.append(buildfile(top_builds[f], top_refs[f]))
for f in FOLDER_REFS:
    out.append(buildfile(folder_builds[f], folder_refs[f]))
out.append(buildfile(P_ASSETS_BUILD, P_ASSETS))

# PBXFileReference
for f in SWIFT_FILES:
    out.append(fileref(swift_refs[f], f, f, "sourcecode.swift"))
for f in TOP_JSON:
    out.append(fileref(top_refs[f], f, f, "text.json"))
for f in FOLDER_REFS:
    out.append(f"\t\t{folder_refs[f]} = {{isa = PBXFileReference; lastKnownFileType = folder; name = {f}; path = {f}; sourceTree = \"<group>\"; }};\n")
out.append(fileref(P_INFO, "Info.plist", "Info.plist", "text.plist.xml"))
out.append(f"\t\t{P_ASSETS} = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; name = Assets.xcassets; path = Assets.xcassets; sourceTree = \"<group>\"; }};\n")
out.append(f"\t\t{P_APP_REF} = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = StudyBot.app; sourceTree = BUILT_PRODUCTS_DIR; }};\n")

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
    + [f"\t\t\t\t{P_INFO}", f"\t\t\t\t{P_ASSETS}", f"\t\t\t\t{P_RES_GROUP}"]
)
res_children = ",\n".join(
    [f"\t\t\t\t{top_refs[f]}" for f in TOP_JSON]
    + [f"\t\t\t\t{folder_refs[f]}" for f in FOLDER_REFS]
)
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
\t\t\tname = StudyBot;
\t\t\tpath = StudyBot;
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
\t\t\tname = StudyBot;
\t\t\tproductName = StudyBot;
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
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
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
    [f"\t\t\t\t{top_builds[f]}" for f in TOP_JSON]
    + [f"\t\t\t\t{folder_builds[f]}" for f in FOLDER_REFS]
    + [f"\t\t\t\t{P_ASSETS_BUILD}"]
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
    "CURRENT_PROJECT_VERSION": "7",
    "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym",
    "GCC_C_LANGUAGE_STANDARD": "gnu17",
    "IPHONEOS_DEPLOYMENT_TARGET": "16.0",
    "LOCALIZATION_PREFS": '""',
    "MARKETING_VERSION": "12.0.1",
    "PRODUCT_BUNDLE_IDENTIFIER": "com.tifen.review",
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
    '"CODE_SIGN_ENTITLEMENTS[sdk=macosx*]"': "StudyBot/StudyBot-macOS.entitlements",
    "DERIVE_MACCATALYST_PRODUCT_BUNDLE_IDENTIFIER": "NO",
    '"ENABLE_HARDENED_RUNTIME[sdk=macosx*]"': "YES",
    "MACOSX_DEPLOYMENT_TARGET": "15.0",
    "SUPPORTED_PLATFORMS": '"iphoneos iphonesimulator macosx"',
    "SUPPORTS_MACCATALYST": "YES",
    "SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD": "NO",
    "INFOPLIST_FILE": "StudyBot/Info.plist",
    "IPHONEOS_DEPLOYMENT_TARGET": "16.0",
    "LD_RUNPATH_SEARCH_PATHS": '("$(inherited)", "@executable_path/Frameworks")',
    "PRODUCT_BUNDLE_IDENTIFIER": "com.tifen.review",
    "PRODUCT_NAME": '"$(TARGET_NAME)"',
    "SDKROOT": "iphoneos",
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

dest = os.path.join(ROOT, "StudyBot.xcodeproj", "project.pbxproj")
with open(dest, "w") as f:
    f.write("".join(out))
print("wrote", dest, os.path.getsize(dest), "bytes")
