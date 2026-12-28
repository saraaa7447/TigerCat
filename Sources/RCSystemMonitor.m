/*
 RCSystemMonitor.m
 TigerCat

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's SystemMetricsService.swift and its SystemInfoKit dependency. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCSystemMonitor.h"
#include <mach/mach_host.h>
#include <sys/types.h>
#include <sys/sysctl.h>

static double RCClampPercentage(double value)
{
    if (value < 0.0) return 0.0;
    if (value > 100.0) return 100.0;
    return value;
}

static unsigned long long RCPhysicalMemory(void)
{
    unsigned long long memsize = 0;
    size_t length = sizeof(memsize);
    unsigned int physmem = 0;

    if (sysctlbyname("hw.memsize", &memsize, &length, NULL, 0) == 0 && memsize > 0) {
        return memsize;
    }
    length = sizeof(physmem);
    if (sysctlbyname("hw.physmem", &physmem, &length, NULL, 0) == 0) {
        return physmem;
    }
    return 0;
}

@implementation RCSystemMonitor

- (id)init
{
    self = [super init];
    if (self != nil) {
        host = mach_host_self();
        hasPreviousTicks = NO;
        [self sample];
    }
    return self;
}

- (void)dealloc
{
    mach_port_deallocate(mach_task_self(), host);
    [super dealloc];
}

- (void)sampleCPU
{
    host_cpu_load_info_data_t load;
    mach_msg_type_number_t count = HOST_CPU_LOAD_INFO_COUNT;
    natural_t used;
    natural_t total;
    int state;

    if (host_statistics(host, HOST_CPU_LOAD_INFO, (host_info_t)&load, &count) != KERN_SUCCESS) {
        return;
    }
    if (hasPreviousTicks) {
        /* natural_t arithmetic wraps correctly when the tick counters do. */
        used = (load.cpu_ticks[CPU_STATE_USER] - previousTicks[CPU_STATE_USER])
             + (load.cpu_ticks[CPU_STATE_SYSTEM] - previousTicks[CPU_STATE_SYSTEM])
             + (load.cpu_ticks[CPU_STATE_NICE] - previousTicks[CPU_STATE_NICE]);
        total = used + (load.cpu_ticks[CPU_STATE_IDLE] - previousTicks[CPU_STATE_IDLE]);
        if (total > 0) {
            cpuPercentage = RCClampPercentage(100.0 * (double)used / (double)total);
        }
    }
    for (state = 0; state < CPU_STATE_MAX; state++) {
        previousTicks[state] = load.cpu_ticks[state];
    }
    hasPreviousTicks = YES;
}

- (void)sampleMemory
{
    vm_statistics_data_t vm;
    mach_msg_type_number_t count = HOST_VM_INFO_COUNT;
    vm_size_t pageSize = 4096;
    unsigned long long total = RCPhysicalMemory();
    unsigned long long used;

    if (total == 0) {
        return;
    }
    if (host_page_size(host, &pageSize) != KERN_SUCCESS) {
        pageSize = 4096;
    }
    if (host_statistics(host, HOST_VM_INFO, (host_info_t)&vm, &count) != KERN_SUCCESS) {
        return;
    }
    /* "Used" as Activity Monitor defined it on Tiger: active + wired. */
    used = ((unsigned long long)vm.active_count + (unsigned long long)vm.wire_count)
         * (unsigned long long)pageSize;
    memoryPercentage = RCClampPercentage(100.0 * (double)used / (double)total);
}

- (void)sample
{
    [self sampleCPU];
    [self sampleMemory];
}

- (double)cpuPercentage { return cpuPercentage; }
- (double)memoryPercentage { return memoryPercentage; }

@end
