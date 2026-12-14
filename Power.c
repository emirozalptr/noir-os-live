#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/ps/IOPowerSources.h>
#include <IOKit/ps/IOPSKeys.h>

int noir_power(int *percentage, int *charging, int *on_battery) {
    if (!percentage || !charging || !on_battery) return 0;
    *percentage = 0; *charging = 0; *on_battery = 0;
    CFTypeRef info = IOPSCopyPowerSourcesInfo();
    if (!info) return 0;
    CFArrayRef sources = IOPSCopyPowerSourcesList(info);
    if (!sources) { CFRelease(info); return 0; }
    int found = 0;
    for (CFIndex i = 0; i < CFArrayGetCount(sources); ++i) {
        CFDictionaryRef entry = IOPSGetPowerSourceDescription(info, CFArrayGetValueAtIndex(sources,i));
        if (!entry) continue;
        CFBooleanRef present = CFDictionaryGetValue(entry, CFSTR(kIOPSIsPresentKey));
        if (present && present != kCFBooleanTrue) continue;
        CFNumberRef current = CFDictionaryGetValue(entry, CFSTR(kIOPSCurrentCapacityKey));
        CFNumberRef maximum = CFDictionaryGetValue(entry, CFSTR(kIOPSMaxCapacityKey));
        int now = 0, max = 0;
        if (!current || !maximum || CFGetTypeID(current) != CFNumberGetTypeID() ||
            CFGetTypeID(maximum) != CFNumberGetTypeID() ||
            !CFNumberGetValue(current,kCFNumberIntType,&now) ||
            !CFNumberGetValue(maximum,kCFNumberIntType,&max) || max <= 0) continue;
        *percentage = now * 100 / max;
        if (*percentage < 0) *percentage = 0;
        if (*percentage > 100) *percentage = 100;
        CFBooleanRef isCharging = CFDictionaryGetValue(entry, CFSTR(kIOPSIsChargingKey));
        *charging = isCharging == kCFBooleanTrue;
        CFStringRef state = CFDictionaryGetValue(entry, CFSTR(kIOPSPowerSourceStateKey));
        *on_battery = state && CFGetTypeID(state) == CFStringGetTypeID() &&
            CFStringCompare(state, CFSTR(kIOPSBatteryPowerValue), 0) == kCFCompareEqualTo;
        found = 1;
        break;
    }
    CFRelease(sources);
    CFRelease(info);
    return found;
}
