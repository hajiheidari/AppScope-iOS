#!/usr/bin/env python3
"""Structural checks runnable on Linux. Does not compile or execute Swift."""
import json
import re
import plistlib
from pathlib import Path
from xml.etree import ElementTree
p=Path(__file__).resolve().parent.parent
raw=(p/"AppScope.xcodeproj/project.pbxproj").read_text()
# Parse the generated OpenStep property list (whitespace/comment tokens omitted).
tokens=re.findall(r'"(?:[^"\\]|\\.)*"|[{}()=;,]|[^\s{}()=;,]+',raw.split("\n",1)[1])
i=0
def token():
    global i
    item=tokens[i]; i+=1
    return item
def parse():
    t=token()
    if t=="{":
        d={}
        while tokens[i]!="}":
            k=parse()
            assert token()=="="
            d[k]=parse()
            assert token()==";"
        assert token()=="}"
        return d
    if t=="(":
        a=[]
        while tokens[i]!=")":
            a.append(parse())
            if tokens[i]==",": token()
        assert token()==")"
        return a
    return json.loads(t) if t.startswith('"') else t
data=parse()
assert i==len(tokens)
objs=data["objects"]
assert data["rootObject"] in objs
assert all(re.fullmatch(r"[0-9A-F]{24}",k) for k in objs)
def walk(v):
    if isinstance(v,dict):
        for x in v.values(): walk(x)
    elif isinstance(v,list):
        for x in v: walk(x)
    elif isinstance(v,str) and re.fullmatch(r"[0-9A-F]{24}",v):
        assert v in objs, "Missing ref: "+v
walk(data)
pr=objs[data["rootObject"]]
targets={objs[t]["name"]:objs[t] for t in pr["targets"]}
assert set(targets)=={"AppScope","AppScopeBroadcast"}
def walk_group(group,path):
    for ref in group["children"]:
        child=objs[ref]
        entry=path/child.get("path","")
        if child["isa"]=="PBXGroup":
            walk_group(child,entry)
        elif child.get("sourceTree")=="<group>":
            assert entry.exists(), entry
walk_group(objs[pr["mainGroup"]],p)
for name, folder in [("AppScope","App"),("AppScopeBroadcast","Extension")]:
    target=targets[name]
    for conf in objs[target["buildConfigurationList"]]["buildConfigurations"]:
        settings=objs[conf]["buildSettings"]
        assert settings["INFOPLIST_FILE"]==folder+"/Info.plist"
        assert settings["CODE_SIGN_ENTITLEMENTS"]==folder+"/AppGroups.entitlements"
    info=plistlib.loads((p/folder/"Info.plist").read_bytes())
    ent=plistlib.loads((p/folder/"AppGroups.entitlements").read_bytes())
    manifest=plistlib.loads((p/folder/"PrivacyInfo.xcprivacy").read_bytes())
    assert ent["com.apple.security.application-groups"]==["$(APP_GROUP_ID)"]
    assert info["AppGroupIdentifier"]=="$(APP_GROUP_ID)"
    assert not manifest["NSPrivacyTracking"]
    assert not manifest["NSPrivacyCollectedDataTypes"]
app=plistlib.loads((p/"App/Info.plist").read_bytes())
extension=plistlib.loads((p/"Extension/Info.plist").read_bytes())
assert app["BroadcastExtensionIdentifier"]=="$(BROADCAST_BUNDLE_ID)"
assert "screen-capture" in app["UIBackgroundModes"]
assert extension["NSExtension"]["NSExtensionPointIdentifier"]=="com.apple.broadcast-services-upload"
assert extension["NSExtension"]["RPBroadcastProcessMode"]=="RPBroadcastProcessModeSampleBuffer"
assert any(objs[x]["isa"]=="PBXCopyFilesBuildPhase" and objs[x]["dstSubfolderSpec"]=="13" for x in targets["AppScope"]["buildPhases"])
assert all(isinstance(json.loads(x.read_text()),dict) for x in p.glob("App/Assets.xcassets/**/Contents.json"))
scheme=ElementTree.parse(p/"AppScope.xcodeproj/xcshareddata/xcschemes/AppScope.xcscheme")
for ref in scheme.iter("BuildableReference"):
    assert ref.attrib["BlueprintIdentifier"] in objs
source="\n".join(x.read_text() for x in list(p.glob("App/*.swift"))+list(p.glob("Shared/*.swift"))+list(p.glob("Extension/*.swift")))
for prohibited in ["URLSession","AVAssetWriter","PHPhotoLibrary","AVAudioRecorder","http://","https://"]:
    assert prohibited not in source, prohibited
assert "VNRecognizeTextRequest" in source and "RPBroadcastSampleHandler" in source and "SCStreamOutput" in source
print(f"PASS: {len(objs)} project objects, both targets, dependencies, plist/entitlements, assets, scheme, offline source checks.")
