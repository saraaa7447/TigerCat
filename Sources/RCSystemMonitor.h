/*
 RCSystemMonitor.h
 TigerCat

 Native replacement for SystemInfoKit (CPU and memory only), using Mach
 host statistics that exist on every Mac OS X release from 10.4 on.

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's SystemMetricsService.swift and its SystemInfoKit dependency. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCCompat.h"
#include <mach/mach.h>

@interface RCSystemMonitor : NSObject {
    host_t host;
    natural_t previousTicks[CPU_STATE_MAX];
    BOOL hasPreviousTicks;
    double cpuPercentage;
    double memoryPercentage;
}

/* Takes a new sample. CPU usage is measured since the previous call. */
- (void)sample;

/* 0-100, from the most recent sample. */
- (double)cpuPercentage;
- (double)memoryPercentage;

@end
