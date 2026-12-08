#!/usr/bin/env python3
"""Generates CardLocker.xcodeproj (Xcode 16+ format with a synchronized App/ folder and a
local Swift package reference to CardLockerKit). Re-run after changing settings below;
new .swift files in App/ are picked up by Xcode automatically, no regeneration needed.

    python3 make_xcodeproj.py [--bundle-id com.example.cardlocker] [--team TEAMID]
"""
import argparse
import hashlib
from pathlib import Path

HERE = Path(__file__).resolve().parent


def oid(name: str) -> str:
    return hashlib.sha1(name.encode()).hexdigest()[:24].upper()


def settings(d: dict) -> str:
    def val(v):
        if isinstance(v, list):
            return "(\n" + "".join(f'\t\t\t\t\t"{x}",\n' for x in v) + "\t\t\t\t)"
        s = str(v)
        return s if s.replace("_", "").replace(".", "").isalnum() and s else f'"{s}"'
    def key(k):
        return f'"{k}"' if "[" in k else k
    return "".join(f"\t\t\t\t{key(k)} = {val(v)};\n" for k, v in sorted(d.items()))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--bundle-id", default="com.dmetzger57.cardlocker")
    ap.add_argument("--team", default="NLHV6235N5", help="Apple Development team ID (\"\" to pick in Xcode)")
    args = ap.parse_args()

    I = {k: oid(k) for k in [
        "project", "target", "app", "appgroup", "maingroup", "products", "sources", "frameworks",
        "resources", "pkgref", "pkgdep", "pkgbuild", "projdebug", "projrelease", "tgtdebug",
        "tgtrelease", "projlist", "tgtlist",
        # UI tests (they drive the demo video)
        "uitarget", "uiproduct", "uigroup", "uisources", "uiframeworks", "uiresources", "uidep", "uiproxy",
        "uidebug", "uirelease", "uilist"]}

    common = {
        "ALWAYS_SEARCH_USER_PATHS": "NO",
        "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS": "YES",
        "CLANG_ENABLE_MODULES": "YES",
        "CLANG_ENABLE_OBJC_ARC": "YES",
        "COPY_PHASE_STRIP": "NO",
        "ENABLE_STRICT_OBJC_MSGSEND": "YES",
        "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
        "GCC_NO_COMMON_BLOCKS": "YES",
        "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
        "LOCALIZATION_PREFERS_STRING_CATALOGS": "YES",
        "SDKROOT": "iphoneos",
    }
    proj_debug = {**common, "DEBUG_INFORMATION_FORMAT": "dwarf", "ENABLE_TESTABILITY": "YES",
                  "GCC_OPTIMIZATION_LEVEL": "0", "ONLY_ACTIVE_ARCH": "YES",
                  "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG $(inherited)",
                  "SWIFT_OPTIMIZATION_LEVEL": "-Onone"}
    proj_release = {**common, "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym", "ENABLE_NS_ASSERTIONS": "NO",
                    "SWIFT_COMPILATION_MODE": "wholemodule", "VALIDATE_PRODUCT": "YES"}
    target = {
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
        "CODE_SIGN_STYLE": "Automatic",
        "INFOPLIST_KEY_NSHumanReadableCopyright": "© 2026 Dennis Metzger. MIT License.",
        "CURRENT_PROJECT_VERSION": (HERE / "BUILD").read_text().strip(),
        "DEVELOPMENT_TEAM": args.team,
        "ENABLE_PREVIEWS": "YES",
        "GENERATE_INFOPLIST_FILE": "YES",
        "INFOPLIST_KEY_CFBundleDisplayName": "cardInventory",
        # Encryption is only Apple's own CryptoKit/CommonCrypto, used to protect the user's data on the
        # device: exempt, so App Store Connect doesn't ask for export documentation (docs/APP_STORE.md).
        "INFOPLIST_KEY_ITSAppUsesNonExemptEncryption": "NO",
        "INFOPLIST_KEY_LSApplicationCategoryType": "public.app-category.finance",
        "INFOPLIST_KEY_NSCameraUsageDescription": "Card Locker uses the camera to scan the front and back of your cards.",
        "INFOPLIST_KEY_NSFaceIDUsageDescription": "Card Locker uses Face ID to unlock your cards instead of your PIN.",
        "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES",
        "INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents": "YES",
        "INFOPLIST_KEY_UILaunchScreen_Generation": "YES",
        "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone": "UIInterfaceOrientationPortrait",
        "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"],
        # VERSION is the user-facing version (e.g. 0.1); BUILD increases with every version (make version)
        "MARKETING_VERSION": (HERE / "VERSION").read_text().strip(),
        "PRODUCT_BUNDLE_IDENTIFIER": args.bundle_id,
        "PRODUCT_NAME": "$(TARGET_NAME)",
        "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
        "SUPPORTS_MACCATALYST": "NO",
        "SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD": "NO",
        "SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD": "NO",
        "SWIFT_EMIT_LOC_STRINGS": "YES",
        "SWIFT_VERSION": "6.0",
        "TARGETED_DEVICE_FAMILY": "1",
    }

    uitests = {
        "CODE_SIGN_STYLE": "Automatic",
        "CURRENT_PROJECT_VERSION": "1",
        "DEVELOPMENT_TEAM": args.team,
        "GENERATE_INFOPLIST_FILE": "YES",
        "MARKETING_VERSION": "1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": args.bundle_id + ".uitests",
        "PRODUCT_NAME": "$(TARGET_NAME)",
        "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
        "SWIFT_EMIT_LOC_STRINGS": "NO",
        "SWIFT_VERSION": "5.0",
        "TARGETED_DEVICE_FAMILY": "1",
        "TEST_TARGET_NAME": "CardLocker",
    }

    pbx = f"""// !$*UTF8*$!
{{
	archiveVersion = 1;
	classes = {{
	}};
	objectVersion = 77;
	objects = {{

/* Begin PBXBuildFile section */
		{I['pkgbuild']} /* CardLockerCore in Frameworks */ = {{isa = PBXBuildFile; productRef = {I['pkgdep']} /* CardLockerCore */; }};
/* End PBXBuildFile section */

/* Begin PBXContainerItemProxy section */
		{I['uiproxy']} /* PBXContainerItemProxy */ = {{
			isa = PBXContainerItemProxy;
			containerPortal = {I['project']} /* Project object */;
			proxyType = 1;
			remoteGlobalIDString = {I['target']};
			remoteInfo = CardLocker;
		}};
/* End PBXContainerItemProxy section */

/* Begin PBXFileReference section */
		{I['app']} /* CardLocker.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = CardLocker.app; sourceTree = BUILT_PRODUCTS_DIR; }};
		{I['uiproduct']} /* CardLockerUITests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = CardLockerUITests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};
/* End PBXFileReference section */

/* Begin PBXFileSystemSynchronizedRootGroup section */
		{I['appgroup']} /* App */ = {{
			isa = PBXFileSystemSynchronizedRootGroup;
			path = App;
			sourceTree = "<group>";
		}};
		{I['uigroup']} /* UITests */ = {{
			isa = PBXFileSystemSynchronizedRootGroup;
			path = UITests;
			sourceTree = "<group>";
		}};
/* End PBXFileSystemSynchronizedRootGroup section */

/* Begin PBXFrameworksBuildPhase section */
		{I['frameworks']} /* Frameworks */ = {{
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
				{I['pkgbuild']} /* CardLockerCore in Frameworks */,
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
		{I['uiframeworks']} /* Frameworks */ = {{
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
		{I['maingroup']} = {{
			isa = PBXGroup;
			children = (
				{I['appgroup']} /* App */,
				{I['uigroup']} /* UITests */,
				{I['products']} /* Products */,
			);
			sourceTree = "<group>";
		}};
		{I['products']} /* Products */ = {{
			isa = PBXGroup;
			children = (
				{I['app']} /* CardLocker.app */,
				{I['uiproduct']} /* CardLockerUITests.xctest */,
			);
			name = Products;
			sourceTree = "<group>";
		}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
		{I['target']} /* CardLocker */ = {{
			isa = PBXNativeTarget;
			buildConfigurationList = {I['tgtlist']} /* Build configuration list for PBXNativeTarget "CardLocker" */;
			buildPhases = (
				{I['sources']} /* Sources */,
				{I['frameworks']} /* Frameworks */,
				{I['resources']} /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
			);
			fileSystemSynchronizedGroups = (
				{I['appgroup']} /* App */,
			);
			name = CardLocker;
			packageProductDependencies = (
				{I['pkgdep']} /* CardLockerCore */,
			);
			productName = CardLocker;
			productReference = {I['app']} /* CardLocker.app */;
			productType = "com.apple.product-type.application";
		}};
		{I['uitarget']} /* CardLockerUITests */ = {{
			isa = PBXNativeTarget;
			buildConfigurationList = {I['uilist']} /* Build configuration list for PBXNativeTarget "CardLockerUITests" */;
			buildPhases = (
				{I['uisources']} /* Sources */,
				{I['uiframeworks']} /* Frameworks */,
				{I['uiresources']} /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
				{I['uidep']} /* PBXTargetDependency */,
			);
			fileSystemSynchronizedGroups = (
				{I['uigroup']} /* UITests */,
			);
			name = CardLockerUITests;
			productName = CardLockerUITests;
			productReference = {I['uiproduct']} /* CardLockerUITests.xctest */;
			productType = "com.apple.product-type.bundle.ui-testing";
		}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
		{I['project']} /* Project object */ = {{
			isa = PBXProject;
			attributes = {{
				BuildIndependentTargetsInParallel = 1;
				LastSwiftUpdateCheck = 1600;
				LastUpgradeCheck = 1600;
				TargetAttributes = {{
					{I['target']} = {{
						CreatedOnToolsVersion = 16.0;
					}};
					{I['uitarget']} = {{
						CreatedOnToolsVersion = 16.0;
						TestTargetID = {I['target']};
					}};
				}};
			}};
			buildConfigurationList = {I['projlist']} /* Build configuration list for PBXProject "CardLocker" */;
			developmentRegion = en;
			hasScannedForEncodings = 0;
			knownRegions = (
				en,
				Base,
			);
			mainGroup = {I['maingroup']};
			minimizedProjectReferenceProxies = 1;
			packageReferences = (
				{I['pkgref']} /* XCLocalSwiftPackageReference "CardLockerKit" */,
			);
			preferredProjectObjectVersion = 77;
			productRefGroup = {I['products']} /* Products */;
			projectDirPath = "";
			projectRoot = "";
			targets = (
				{I['target']} /* CardLocker */,
				{I['uitarget']} /* CardLockerUITests */,
			);
		}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
		{I['resources']} /* Resources */ = {{
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
		{I['uiresources']} /* Resources */ = {{
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
		{I['sources']} /* Sources */ = {{
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
		{I['uisources']} /* Sources */ = {{
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
		{I['uidep']} /* PBXTargetDependency */ = {{
			isa = PBXTargetDependency;
			target = {I['target']} /* CardLocker */;
			targetProxy = {I['uiproxy']} /* PBXContainerItemProxy */;
		}};
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
		{I['projdebug']} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
{settings(proj_debug)}			}};
			name = Debug;
		}};
		{I['projrelease']} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
{settings(proj_release)}			}};
			name = Release;
		}};
		{I['tgtdebug']} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
{settings(target)}			}};
			name = Debug;
		}};
		{I['tgtrelease']} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
{settings(target)}			}};
			name = Release;
		}};
		{I['uidebug']} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
{settings(uitests)}			}};
			name = Debug;
		}};
		{I['uirelease']} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
{settings(uitests)}			}};
			name = Release;
		}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
		{I['projlist']} /* Build configuration list for PBXProject "CardLocker" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{I['projdebug']} /* Debug */,
				{I['projrelease']} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
		{I['tgtlist']} /* Build configuration list for PBXNativeTarget "CardLocker" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{I['tgtdebug']} /* Debug */,
				{I['tgtrelease']} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
		{I['uilist']} /* Build configuration list for PBXNativeTarget "CardLockerUITests" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{I['uidebug']} /* Debug */,
				{I['uirelease']} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
/* End XCConfigurationList section */

/* Begin XCLocalSwiftPackageReference section */
		{I['pkgref']} /* XCLocalSwiftPackageReference "CardLockerKit" */ = {{
			isa = XCLocalSwiftPackageReference;
			relativePath = CardLockerKit;
		}};
/* End XCLocalSwiftPackageReference section */

/* Begin XCSwiftPackageProductDependency section */
		{I['pkgdep']} /* CardLockerCore */ = {{
			isa = XCSwiftPackageProductDependency;
			productName = CardLockerCore;
		}};
/* End XCSwiftPackageProductDependency section */
	}};
	rootObject = {I['project']} /* Project object */;
}}
"""
    out = HERE / "CardLocker.xcodeproj"
    out.mkdir(exist_ok=True)
    (out / "project.pbxproj").write_text(pbx)
    ws = out / "project.xcworkspace"
    ws.mkdir(exist_ok=True)
    (ws / "contents.xcworkspacedata").write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n<Workspace\n   version = "1.0">\n'
        '   <FileRef\n      location = "self:">\n   </FileRef>\n</Workspace>\n')
    schemes = out / "xcshareddata" / "xcschemes"
    schemes.mkdir(parents=True, exist_ok=True)
    app_ref = f'''<BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{I['target']}"
               BuildableName = "CardLocker.app"
               BlueprintName = "CardLocker"
               ReferencedContainer = "container:CardLocker.xcodeproj">
            </BuildableReference>'''
    (schemes / "CardLocker.xcscheme").write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "1600" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = "YES" buildForRunning = "YES" buildForProfiling = "YES" buildForArchiving = "YES" buildForAnalyzing = "YES">
            {app_ref}
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference skipped = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{I['uitarget']}"
               BuildableName = "CardLockerUITests.xctest"
               BlueprintName = "CardLockerUITests"
               ReferencedContainer = "container:CardLocker.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle = "0" useCustomWorkingDirectory = "NO" ignoresPersistentStateOnLaunch = "NO" debugDocumentVersioning = "YES" debugServiceExtension = "internal" allowLocationSimulation = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
            {app_ref}
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration = "Release" shouldUseLaunchSchemeArgsEnv = "YES" savedToolIdentifier = "" useCustomWorkingDirectory = "NO" debugDocumentVersioning = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
            {app_ref}
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction buildConfiguration = "Release" revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
''')
    print(f"wrote {out}")


if __name__ == "__main__":
    main()
