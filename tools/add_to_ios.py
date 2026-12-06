#!/usr/bin/env python3
"""Adds the watch app and its widgets to the iPhone app's Xcode project, so the watch ships inside the iPhone app.

    python3 -I tools/add_to_ios.py ../ios/MuslimSalat.xcodeproj/project.pbxproj

The iPhone project keeps its own files; this only adds objects that point at ../apple-watch (the watch sources are not copied),
an "Embed Watch Content" phase and a dependency on the iPhone app target. Refuses to run twice.
Needs the iPhone project in the "quoted keys" style it is written in today.
"""
import re
import sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
assert "AB0000000000000000000001" not in text, "the watch is already in this project"


def one(pattern, flags=0):
    found = re.findall(pattern, text, flags)
    assert len(found) == 1, (pattern, len(found))
    return found[0]


def i(n):
    return f"AB{n:022d}"


# What the iPhone project calls things
app_target = [m.group(1) for m in re.finditer(r'"(\w{24})" = \{\n\t\t\t"isa" = "PBXNativeTarget";.*?\n\t\t\};\n', text, re.S) if '"name" = "MuslimSalat";' in m.group(0)]
assert len(app_target) == 1
app_target = app_target[0]
project = one(r'"(\w{24})" = \{\s*"isa" = "PBXProject";')
main_group = one(r'"mainGroup" = "(\w{24})";')
products_group = one(r'"productRefGroup" = "(\w{24})";')

G_WATCH, G_SHARED, G_WIDGETS = i(1), i(2), i(3)
PKG, DEP_APP, DEP_WID, BF_APP, BF_WID = i(4), i(5), i(6), i(7), i(8)
REF_APP, REF_WID = i(9), i(10)
T_APP, T_WID = i(11), i(12)
PH_SRC_A, PH_FW_A, PH_RES_A, PH_EMB_A = i(13), i(14), i(15), i(16)
PH_SRC_W, PH_FW_W, PH_RES_W = i(17), i(18), i(19)
BF_EMB, PX_WID, TD_WID, PX_APP, TD_APP, PH_WATCH = i(20), i(21), i(22), i(23), i(24), i(25)
CL_APP, CD_APP, CR_APP, CL_WID, CD_WID, CR_WID = i(26), i(27), i(28), i(29), i(30), i(31)
BF_EMB2 = i(32)

SHARED = ('CODE_SIGN_STYLE = Automatic; SDKROOT = watchos; TARGETED_DEVICE_FAMILY = 4; WATCHOS_DEPLOYMENT_TARGET = 10.0; '
          'SWIFT_VERSION = 5.0; GENERATE_INFOPLIST_FILE = YES; SWIFT_EMIT_LOC_STRINGS = YES;')
APP_SETTINGS = (SHARED + ' ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon; ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor; '
                'CODE_SIGN_ENTITLEMENTS = "../apple-watch/Watch.entitlements"; INFOPLIST_FILE = "../apple-watch/Watch-Info.plist"; '
                'LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks", ); '
                'PRODUCT_BUNDLE_IDENTIFIER = com.muslimsalat.app.watchkitapp; PRODUCT_NAME = MuslimSalat; SKIP_INSTALL = YES;')
WID_SETTINGS = (SHARED + ' CODE_SIGN_ENTITLEMENTS = "../apple-watch/Widgets.entitlements"; INFOPLIST_FILE = "../apple-watch/Widgets-Info.plist"; '
                'LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks", "@executable_path/../../Frameworks", ); '
                'PRODUCT_BUNDLE_IDENTIFIER = com.muslimsalat.app.watchkitapp.widgets; PRODUCT_NAME = SalatWidgets; SKIP_INSTALL = YES;')

new = f"""
		{G_WATCH} /* Watch app */ = {{isa = PBXFileSystemSynchronizedRootGroup; name = "Watch app"; path = "../apple-watch/Watch"; sourceTree = "<group>"; }};
		{G_SHARED} /* Watch shared */ = {{isa = PBXFileSystemSynchronizedRootGroup; name = "Watch shared"; path = "../apple-watch/Shared"; sourceTree = "<group>"; }};
		{G_WIDGETS} /* Watch widgets */ = {{isa = PBXFileSystemSynchronizedRootGroup; name = "Watch widgets"; path = "../apple-watch/Widgets"; sourceTree = "<group>"; }};
		{PKG} /* SalatCore */ = {{isa = XCLocalSwiftPackageReference; relativePath = "../apple-watch/Core"; }};
		{DEP_APP} = {{isa = XCSwiftPackageProductDependency; productName = SalatCore; }};
		{DEP_WID} = {{isa = XCSwiftPackageProductDependency; productName = SalatCore; }};
		{BF_APP} = {{isa = PBXBuildFile; productRef = {DEP_APP}; }};
		{BF_WID} = {{isa = PBXBuildFile; productRef = {DEP_WID}; }};
		{REF_APP} /* MuslimSalat.app (watch) */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = MuslimSalat.app; sourceTree = BUILT_PRODUCTS_DIR; }};
		{REF_WID} /* SalatWidgets.appex (watch) */ = {{isa = PBXFileReference; explicitFileType = "wrapper.app-extension"; includeInIndex = 0; path = SalatWidgets.appex; sourceTree = BUILT_PRODUCTS_DIR; }};
		{PH_SRC_A} = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};
		{PH_FW_A} = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ({BF_APP}, ); runOnlyForDeploymentPostprocessing = 0; }};
		{PH_RES_A} = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};
		{PH_SRC_W} = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};
		{PH_FW_W} = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ({BF_WID}, ); runOnlyForDeploymentPostprocessing = 0; }};
		{PH_RES_W} = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};
		{BF_EMB} = {{isa = PBXBuildFile; fileRef = {REF_WID}; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};
		{PH_EMB_A} /* Embed Foundation Extensions */ = {{isa = PBXCopyFilesBuildPhase; buildActionMask = 2147483647; dstPath = ""; dstSubfolderSpec = 13; files = ({BF_EMB}, ); name = "Embed Foundation Extensions"; runOnlyForDeploymentPostprocessing = 0; }};
		{PX_WID} = {{isa = PBXContainerItemProxy; containerPortal = {project}; proxyType = 1; remoteGlobalIDString = {T_WID}; remoteInfo = "Watch widgets"; }};
		{TD_WID} = {{isa = PBXTargetDependency; target = {T_WID}; targetProxy = {PX_WID}; }};
		{PX_APP} = {{isa = PBXContainerItemProxy; containerPortal = {project}; proxyType = 1; remoteGlobalIDString = {T_APP}; remoteInfo = "Watch app"; }};
		{TD_APP} = {{isa = PBXTargetDependency; target = {T_APP}; targetProxy = {PX_APP}; }};
		{BF_EMB2} = {{isa = PBXBuildFile; fileRef = {REF_APP}; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};
		{PH_WATCH} /* Embed Watch Content */ = {{isa = PBXCopyFilesBuildPhase; buildActionMask = 2147483647; dstPath = "$(CONTENTS_FOLDER_PATH)/Watch"; dstSubfolderSpec = 16; files = ({BF_EMB2}, ); name = "Embed Watch Content"; runOnlyForDeploymentPostprocessing = 0; }};
		{T_APP} /* Watch app */ = {{isa = PBXNativeTarget; buildConfigurationList = {CL_APP}; buildPhases = ({PH_SRC_A}, {PH_FW_A}, {PH_RES_A}, {PH_EMB_A}, ); buildRules = (); dependencies = ({TD_WID}, ); fileSystemSynchronizedGroups = ({G_WATCH}, {G_SHARED}, ); name = "Watch app"; packageProductDependencies = ({DEP_APP}, ); productName = "Watch app"; productReference = {REF_APP}; productType = "com.apple.product-type.application"; }};
		{T_WID} /* Watch widgets */ = {{isa = PBXNativeTarget; buildConfigurationList = {CL_WID}; buildPhases = ({PH_SRC_W}, {PH_FW_W}, {PH_RES_W}, ); buildRules = (); dependencies = (); fileSystemSynchronizedGroups = ({G_WIDGETS}, {G_SHARED}, ); name = "Watch widgets"; packageProductDependencies = ({DEP_WID}, ); productName = "Watch widgets"; productReference = {REF_WID}; productType = "com.apple.product-type.app-extension"; }};
		{CD_APP} /* Debug */ = {{isa = XCBuildConfiguration; buildSettings = {{{APP_SETTINGS}}}; name = Debug; }};
		{CR_APP} /* Release */ = {{isa = XCBuildConfiguration; buildSettings = {{{APP_SETTINGS}}}; name = Release; }};
		{CL_APP} = {{isa = XCConfigurationList; buildConfigurations = ({CD_APP}, {CR_APP}, ); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};
		{CD_WID} /* Debug */ = {{isa = XCBuildConfiguration; buildSettings = {{{WID_SETTINGS}}}; name = Debug; }};
		{CR_WID} /* Release */ = {{isa = XCBuildConfiguration; buildSettings = {{{WID_SETTINGS}}}; name = Release; }};
		{CL_WID} = {{isa = XCConfigurationList; buildConfigurations = ({CD_WID}, {CR_WID}, ); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};
"""

# 1. the new objects, just before the end of "objects"
marker = '\t};\n\t"rootObject"'
assert text.count(marker) == 1
text = text.replace(marker, new + marker)


def add_to_list(owner_pattern, list_name, ids, after_last=True):
    """Appends ids to the list `list_name` of the object whose text matches owner_pattern."""
    global text
    m = re.search(owner_pattern, text, re.S)
    assert m, owner_pattern
    block_start = m.start()
    key = f'"{list_name}" = ('
    at = text.index(key, block_start)
    end = text.index(")", at)
    insert = "".join(f'\t\t\t\t"{x}",\n' for x in ids)
    text = text[:end].rstrip("\t") + insert + "\t\t\t" + text[end:]


# 2. the iPhone app target embeds the watch app and depends on it
add_to_list(rf'"{app_target}" = \{{\s*"isa" = "PBXNativeTarget"', "buildPhases", [PH_WATCH])
add_to_list(rf'"{app_target}" = \{{\s*"isa" = "PBXNativeTarget"', "dependencies", [TD_APP])
# 3. the project lists the new targets, the package, the groups and the products
add_to_list(rf'"{project}" = \{{\s*"isa" = "PBXProject"', "targets", [T_APP, T_WID])
add_to_list(rf'"{project}" = \{{\s*"isa" = "PBXProject"', "packageReferences", [PKG])
add_to_list(rf'"{main_group}" = \{{\s*"isa" = "PBXGroup"', "children", [G_WATCH, G_SHARED, G_WIDGETS])
add_to_list(rf'"{products_group}" = \{{\s*"isa" = "PBXGroup"', "children", [REF_APP, REF_WID])

open(path, "w", encoding="utf-8").write(text)
print("watch app and widgets added to", path)
