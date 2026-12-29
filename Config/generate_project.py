#!/usr/bin/env python3
"""Generate the dependency-free Xcode project. Run only if project needs regeneration."""
from pathlib import Path
import json
import re

root = Path(__file__).resolve().parent.parent
objects = {}
counter = 0
class Ref(str): pass
def add(isa, **data):
    global counter
    counter += 1
    ref = Ref(f"{counter:024X}")
    objects[ref] = {"isa": isa, **data}
    return ref

def plist(value, level=0):
    pad = "\t" * level
    if isinstance(value, Ref):
        return str(value)
    if isinstance(value, str):
        return json.dumps(value, ensure_ascii=False)
    if isinstance(value, (int, float)):
        return str(value)
    if isinstance(value, list):
        if not value: return "()"
        return "(\n" + "".join("\t" * (level+1) + plist(v, level+1) + ",\n" for v in value) + pad + ")"
    if isinstance(value, dict):
        if not value: return "{}"
        return "{\n" + "".join("\t" * (level+1) + (str(k) if isinstance(k, Ref) or re.fullmatch(r"[a-zA-Z0-9_]+",str(k)) else json.dumps(str(k))) + " = " + plist(v, level+1) + ";\n" for k,v in value.items()) + pad + "}"
    raise TypeError(value)

def fileref(path, type_):
    return add("PBXFileReference", lastKnownFileType=type_, path=path, sourceTree="<group>")
def group(path, children):
    return add("PBXGroup", path=path, children=children, sourceTree="<group>")
def buildfile(ref, **settings):
    return add("PBXBuildFile", fileRef=ref, **({"settings": settings} if settings else {}))
def phase(isa, files, **kw):
    return add(isa, buildActionMask=2147483647, files=files, runOnlyForDeploymentPostprocessing=0, **kw)
def config_list(settings_debug, settings_release, *, base=None):
    refs = []
    for name, settings in [("Debug",settings_debug),("Release",settings_release)]:
        refs.append(add("XCBuildConfiguration", buildSettings=settings, name=name, **({"baseConfigurationReference":base} if base else {})))
    return add("XCConfigurationList",buildConfigurations=refs, defaultConfigurationIsVisible=0,defaultConfigurationName="Release")

app_swift=[fileref(f,"sourcecode.swift") for f in ("AppScopeApp.swift","ContentView.swift","ModernCapture.swift")]
ext_swift=[fileref("SampleHandler.swift","sourcecode.swift")]
shared_swift=[fileref(f,"sourcecode.swift") for f in ("ScanModels.swift","AppCatalog.swift","FrameFilter.swift","ScanEngine.swift","NameNormalizer.swift")]
app_plist=fileref("Info.plist","text.plist.xml")
ext_plist=fileref("Info.plist","text.plist.xml")
app_ent=fileref("AppGroups.entitlements","text.plist.entitlements")
ext_ent=fileref("AppGroups.entitlements","text.plist.entitlements")
app_priv=fileref("PrivacyInfo.xcprivacy","text.xml")
ext_priv=fileref("PrivacyInfo.xcprivacy","text.xml")
assets=fileref("Assets.xcassets","folder.assetcatalog")
xcconfig=fileref("BuildSettings.xcconfig","text.xcconfig")

app_product=add("PBXFileReference", explicitFileType="wrapper.application", includeInIndex=0, path="AppScope.app", sourceTree="BUILT_PRODUCTS_DIR")
ext_product=add("PBXFileReference", explicitFileType="wrapper.app-extension", includeInIndex=0, path="AppScopeBroadcast.appex", sourceTree="BUILT_PRODUCTS_DIR")
products=add("PBXGroup", name="Products", children=[app_product,ext_product], sourceTree="<group>")
main=add("PBXGroup",children=[
    group("App",app_swift+[app_plist,app_ent,app_priv,assets]),
    group("Extension",ext_swift+[ext_plist,ext_ent,ext_priv]),
    group("Shared",shared_swift),group("Config",[xcconfig]),products],sourceTree="<group>")
common={
    "ALWAYS_SEARCH_USER_PATHS":"NO","CLANG_ENABLE_MODULES":"YES","CLANG_ENABLE_OBJC_ARC":"YES",
    "SDKROOT":"iphoneos","SUPPORTED_PLATFORMS":"iphoneos iphonesimulator",
    "TARGETED_DEVICE_FAMILY":"1","ENABLE_USER_SCRIPT_SANDBOXING":"YES","SWIFT_EMIT_LOC_STRINGS":"NO",
    "GCC_C_LANGUAGE_STANDARD":"gnu17",
}
proj_cfg=config_list(
    {**common,"DEBUG_INFORMATION_FORMAT":"dwarf","SWIFT_OPTIMIZATION_LEVEL":"-Onone","SWIFT_ACTIVE_COMPILATION_CONDITIONS":"DEBUG","ONLY_ACTIVE_ARCH":"YES","ENABLE_TESTABILITY":"YES"},
    {**common,"DEBUG_INFORMATION_FORMAT":"dwarf-with-dsym","SWIFT_COMPILATION_MODE":"wholemodule","SWIFT_OPTIMIZATION_LEVEL":"-O","VALIDATE_PRODUCT":"YES"},base=xcconfig)
app_settings={
    "PRODUCT_NAME":"AppScope","PRODUCT_BUNDLE_IDENTIFIER":"$(APP_BUNDLE_ID)","INFOPLIST_FILE":"App/Info.plist",
    "GENERATE_INFOPLIST_FILE":"NO","CODE_SIGN_ENTITLEMENTS":"App/AppGroups.entitlements",
    "ASSETCATALOG_COMPILER_APPICON_NAME":"AppIcon","ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME":"AccentColor",
    "LD_RUNPATH_SEARCH_PATHS":["$(inherited)","@executable_path/Frameworks"],
    "SKIP_INSTALL":"NO","SUPPORTS_MACCATALYST":"NO","SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD":"NO",
}
ext_settings={
    "PRODUCT_NAME":"AppScopeBroadcast","PRODUCT_BUNDLE_IDENTIFIER":"$(BROADCAST_BUNDLE_ID)","INFOPLIST_FILE":"Extension/Info.plist",
    "GENERATE_INFOPLIST_FILE":"NO","CODE_SIGN_ENTITLEMENTS":"Extension/AppGroups.entitlements",
    "APPLICATION_EXTENSION_API_ONLY":"YES","SKIP_INSTALL":"YES",
    "LD_RUNPATH_SEARCH_PATHS":["$(inherited)","@executable_path/Frameworks","@executable_path/../../Frameworks"],
}
app_configs=config_list(app_settings,app_settings)
ext_configs=config_list(ext_settings,ext_settings)
app_phases=[
    phase("PBXSourcesBuildPhase",[buildfile(r) for r in app_swift+shared_swift]),
    phase("PBXFrameworksBuildPhase",[]),
    phase("PBXResourcesBuildPhase",[buildfile(assets),buildfile(app_priv)]),
    phase("PBXCopyFilesBuildPhase",[buildfile(ext_product,ATTRIBUTES=["RemoveHeadersOnCopy"])],dstPath="",dstSubfolderSpec=13,name="Embed App Extensions")
]
ext_phases=[
    phase("PBXSourcesBuildPhase",[buildfile(r) for r in ext_swift+shared_swift]),
    phase("PBXFrameworksBuildPhase",[]),
    phase("PBXResourcesBuildPhase",[buildfile(ext_priv)])
]
app_target=add("PBXNativeTarget",buildConfigurationList=app_configs,buildPhases=app_phases,buildRules=[],dependencies=[],name="AppScope",productName="AppScope",productReference=app_product,productType="com.apple.product-type.application")
ext_target=add("PBXNativeTarget",buildConfigurationList=ext_configs,buildPhases=ext_phases,buildRules=[],dependencies=[],name="AppScopeBroadcast",productName="AppScopeBroadcast",productReference=ext_product,productType="com.apple.product-type.app-extension")
project=add("PBXProject",attributes={"BuildIndependentTargetsInParallel":"YES","LastSwiftUpdateCheck":"1600","LastUpgradeCheck":"1600","TargetAttributes":{
    app_target:{"CreatedOnToolsVersion":"16.0","SystemCapabilities":{"com.apple.ApplicationGroups.iOS":{"enabled":1}}},
    ext_target:{"CreatedOnToolsVersion":"16.0","SystemCapabilities":{"com.apple.ApplicationGroups.iOS":{"enabled":1}}}
}},buildConfigurationList=proj_cfg,compatibilityVersion="Xcode 14.0",developmentRegion="en",hasScannedForEncodings=0,knownRegions=["en","Base"],mainGroup=main,productRefGroup=products,projectDirPath="",projectRoot="",targets=[app_target,ext_target])
proxy=add("PBXContainerItemProxy",containerPortal=project,proxyType=1,remoteGlobalIDString=ext_target,remoteInfo="AppScopeBroadcast")
dependency=add("PBXTargetDependency",target=ext_target,targetProxy=proxy)
objects[app_target]["dependencies"]=[dependency]
out={"archiveVersion":1,"classes":{},"objectVersion":56,"objects":objects,"rootObject":project}
path=root/"AppScope.xcodeproj/project.pbxproj"
path.write_text("// !$*UTF8*$!\n"+plist(out)+"\n")
scheme=f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.7">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
    <BuildActionEntries>
      <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
        <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app_target}" BuildableName="AppScope.app" BlueprintName="AppScope" ReferencedContainer="container:AppScope.xcodeproj"/>
      </BuildActionEntry>
    </BuildActionEntries>
  </BuildAction>
  <TestAction buildConfiguration="Debug" shouldUseLaunchSchemeArgsEnv="YES"/>
  <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">
    <BuildableProductRunnable runnableDebuggingMode="0">
      <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app_target}" BuildableName="AppScope.app" BlueprintName="AppScope" ReferencedContainer="container:AppScope.xcodeproj"/>
    </BuildableProductRunnable>
  </LaunchAction>
  <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">
    <BuildableProductRunnable runnableDebuggingMode="0">
      <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app_target}" BuildableName="AppScope.app" BlueprintName="AppScope" ReferencedContainer="container:AppScope.xcodeproj"/>
    </BuildableProductRunnable>
  </ProfileAction>
  <AnalyzeAction buildConfiguration="Debug"/>
  <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
'''
(root/"AppScope.xcodeproj/xcshareddata/xcschemes/AppScope.xcscheme").write_text(scheme)
print(f"Generated {len(objects)} project objects: {path}")
