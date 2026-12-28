/*
 RCLoginItem.h
 TigerCat

 Launch-at-login for every macOS from 10.4 on, without linking anything
 newer than the 10.4 SDK:
   - macOS 13+:      SMAppService (looked up at run time)
   - Mac OS X 10.5+: LSSharedFileList session login items (looked up at run time)
   - Mac OS X 10.4:  loginwindow's AutoLaunchedApplicationDictionary

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's LaunchAtLoginRepository.swift. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCCompat.h"

BOOL RCLoginItemIsEnabled(void);
BOOL RCLoginItemSetEnabled(BOOL enabled);
