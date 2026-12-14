#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <math.h>
#include <pthread.h>
#include <stdbool.h>
#include <string.h>

// Apple Silicon thermal events use an undocumented IOKit interface. Missing
// symbols or unrecognized sensors deliberately produce NAN, never a guess.
typedef void *(*CreateClient)(CFAllocatorRef);
typedef void (*SetMatching)(void *, CFDictionaryRef);
typedef CFArrayRef (*CopyServices)(void *);
typedef CFTypeRef (*CopyProperty)(void *, CFStringRef);
typedef void *(*CopyEvent)(void *, int64_t, int32_t, int64_t);
typedef double (*GetFloat)(void *, uint32_t);

static pthread_once_t api_once = PTHREAD_ONCE_INIT;
static pthread_mutex_t client_lock = PTHREAD_MUTEX_INITIALIZER;
static void *handle, *client;
static CreateClient create;
static SetMatching match;
static CopyServices services;
static CopyProperty property;
static CopyEvent event;
static GetFloat value;

static void initialize_api(void) {
    handle = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY);
    if (!handle) return;
    create = (CreateClient)dlsym(handle, "IOHIDEventSystemClientCreate");
    match = (SetMatching)dlsym(handle, "IOHIDEventSystemClientSetMatching");
    services = (CopyServices)dlsym(handle, "IOHIDEventSystemClientCopyServices");
    property = (CopyProperty)dlsym(handle, "IOHIDServiceClientCopyProperty");
    event = (CopyEvent)dlsym(handle, "IOHIDServiceClientCopyEvent");
    value = (GetFloat)dlsym(handle, "IOHIDEventGetFloatValue");
}

double noir_chip_temp(void) {
    pthread_once(&api_once, initialize_api);
    if (!create || !match || !services || !property || !event || !value) return NAN;
    pthread_mutex_lock(&client_lock);
    if (!client) {
        client = create(kCFAllocatorDefault);
        if (!client) { pthread_mutex_unlock(&client_lock); return NAN; }
        int page = 0xff00, usage = 5;
        CFNumberRef p = CFNumberCreate(NULL, kCFNumberIntType, &page);
        CFNumberRef u = CFNumberCreate(NULL, kCFNumberIntType, &usage);
        if (!p || !u) {
            if (p) CFRelease(p);
            if (u) CFRelease(u);
            pthread_mutex_unlock(&client_lock);
            return NAN;
        }
        const void *keys[] = {CFSTR("PrimaryUsagePage"), CFSTR("PrimaryUsage")};
        const void *values[] = {p, u};
        CFDictionaryRef dict = CFDictionaryCreate(NULL, keys, values, 2,
            &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
        if (dict) { match(client, dict); CFRelease(dict); }
        CFRelease(p); CFRelease(u);
        if (!dict) { pthread_mutex_unlock(&client_lock); return NAN; }
    }
    CFArrayRef list = services(client);
    if (!list) { pthread_mutex_unlock(&client_lock); return NAN; }
    double sum = 0;
    int count = 0;
    for (CFIndex i = 0; i < CFArrayGetCount(list); ++i) {
        void *sensor = (void *)CFArrayGetValueAtIndex(list, i);
        CFTypeRef name = property(sensor, CFSTR("Product"));
        char text[128] = {0};
        if (name && CFGetTypeID(name) == CFStringGetTypeID())
            CFStringGetCString((CFStringRef)name, text, sizeof(text), kCFStringEncodingUTF8);
        if (name) CFRelease(name);
        // Prefer CPU cluster sensors. Some M5 systems expose only PMU die
        // sensors; those are labeled as chip temperature in the UI.
        if (!strstr(text, "pACC") && !strstr(text, "eACC") &&
            !strstr(text, "CPU") && !strstr(text, "cpu") &&
            !strstr(text, "PMU tdie")) continue;
        void *reading = event(sensor, 15, 0, 0);
        if (!reading) continue;
        double degrees = value(reading, 15U << 16);
        CFRelease(reading);
        if (isfinite(degrees) && degrees >= 10 && degrees <= 110) {
            sum += degrees;
            ++count;
        }
    }
    CFRelease(list);
    pthread_mutex_unlock(&client_lock);
    return count ? sum / count : NAN;
}
