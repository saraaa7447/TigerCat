/*
 main.m
 TigerCat

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's RunCatNeoApp.swift. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCCompat.h"
#import "RCAppDelegate.h"

int main(int argc, const char *argv[])
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    NSApplication *application = [NSApplication sharedApplication];
    RCAppDelegate *delegate = [[RCAppDelegate alloc] init];

    [application setDelegate:delegate];
    [application run];

    [delegate release];
    [pool release];
    return 0;
}
