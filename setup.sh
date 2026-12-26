#!/bin/bash
set -e

cat > Makefile <<'EOF'
TARGET := iphone:clang:latest:15.0
ARCHS := arm64
INSTALL_TARGET_PROCESSES := Barbosa

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := ffbarbosa
ffbarbosa_FILES := Tweak.xm FFIL2CPP.mm FFConfig.mm FFBarbosa.mm FFAim.mm FFESP.mm FFMenu.mm FFKeyBypass.mm
ffbarbosa_CFLAGS := -fobjc-arc -std=c++17 -I. -Wno-deprecated-declarations
ffbarbosa_LDFLAGS := -undefined dynamic_lookup
ffbarbosa_FRAMEWORKS := Foundation UIKit CoreGraphics QuartzCore

include $(THEOS_MAKE_PATH)/tweak.mk
EOF

cat > control <<'EOF'
Package: com.ffbarbosa.menu
Name: ffbarbosa
Version: 1.0
Architecture: iphoneos-arm
Description: FF Barbosa menu
Maintainer: he
Author: he
Section: Tweaks
EOF

cat > FFIL2CPP.h <<'EOF'
#pragma once
#include <cstdint>
#include <cstddef>

struct Il2CppDomain;
struct Il2CppAssembly;
struct Il2CppImage;
struct Il2CppClass;
struct Il2CppField;
struct Il2CppMethod;
struct Il2CppType;
struct Il2CppObject;

extern "C" {
    Il2CppDomain* il2cpp_domain_get();
    const Il2CppAssembly* const* il2cpp_domain_get_assemblies(const Il2CppDomain*, size_t*);
    Il2CppImage* il2cpp_assembly_get_image(const Il2CppAssembly*);
    const char* il2cpp_image_get_name(Il2CppImage*);
    size_t il2cpp_image_get_class_count(Il2CppImage*);
    Il2CppClass* il2cpp_image_get_class(Il2CppImage*, size_t);
    const char* il2cpp_class_get_name(Il2CppClass*);
    const char* il2cpp_class_get_namespace(Il2CppClass*);
    const Il2CppField* il2cpp_class_get_fields(Il2CppClass*, void**);
    const char* il2cpp_field_get_name(const Il2CppField*);
    size_t il2cpp_field_get_offset(const Il2CppField*);
    const Il2CppType* il2cpp_field_get_type(const Il2CppField*);
    const Il2CppMethod* il2cpp_class_get_methods(Il2CppClass*, void**);
    const char* il2cpp_method_get_name(const Il2CppMethod*);
    uint32_t il2cpp_method_get_param_count(const Il2CppMethod*);
    const Il2CppType* il2cpp_method_get_param(const Il2CppMethod*, uint32_t);
    const Il2CppType* il2cpp_method_get_return_type(const Il2CppMethod*);
    const char* il2cpp_type_get_name(const Il2CppType*);
    Il2CppClass* il2cpp_class_from_name(Il2CppImage*, const char*, const char*);
    const Il2CppField* il2cpp_class_get_field_from_name(Il2CppClass*, const char*);
    const Il2CppMethod* il2cpp_class_get_method_from_name(Il2CppClass*, const char*, int);
    Il2CppObject* il2cpp_runtime_invoke(const Il2CppMethod*, void*, void**, Il2CppObject**);
    Il2CppClass* il2cpp_class_get_parent(Il2CppClass*);
    const Il2CppType* il2cpp_class_get_type(Il2CppClass*);
    Il2CppObject* il2cpp_object_new(Il2CppClass*);
    Il2CppClass* il2cpp_class_from_type(const Il2CppType*);
    void* il2cpp_object_unbox(Il2CppObject*);
    Il2CppObject* il2cpp_value_box(Il2CppClass*, void*);
}

uintptr_t FFUnityBase(void);
bool FFIL2CPPReady(void);
Il2CppClass* FFClass(const char *ns, const char *name);
size_t FFFieldOffset(Il2CppClass *klass, const char *field);
EOF

cat > FFIL2CPP.mm <<'EOF'
#import "FFIL2CPP.h"
#import <mach-o/dyld.h>
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#include <string.h>

static uintptr_t g_unityBase = 0;

uintptr_t FFUnityBase(void) {
    if (g_unityBase) return g_unityBase;
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char *name = _dyld_get_image_name(i);
        if (name && strstr(name, "UnityFramework")) {
            g_unityBase = (uintptr_t)_dyld_get_image_header(i);
            return g_unityBase;
        }
    }
    return 0;
}

bool FFIL2CPPReady(void) {
    if (FFUnityBase() == 0) return false;
    return il2cpp_domain_get() != NULL;
}

Il2CppClass* FFClass(const char *ns, const char *name) {
    size_t count = 0;
    const Il2CppAssembly *const *assemblies =
        il2cpp_domain_get_assemblies(il2cpp_domain_get(), &count);
    if (!assemblies) return NULL;
    for (size_t i = 0; i < count && assemblies[i]; i++) {
        Il2CppImage *img = il2cpp_assembly_get_image(assemblies[i]);
        Il2CppClass *k = il2cpp_class_from_name(img, ns, name);
        if (k) return k;
    }
    return NULL;
}

size_t FFFieldOffset(Il2CppClass *klass, const char *field) {
    if (!klass) return 0;
    const Il2CppField *f = il2cpp_class_get_field_from_name(klass, field);
    return f ? il2cpp_field_get_offset(f) : 0;
}
EOF

cat > FFConfig.h <<'EOF'
#pragma once
#import <Foundation/Foundation.h>

@interface FFConfig : NSObject
+ (instancetype)shared;
@property (nonatomic) BOOL aimEnabled;
@property (nonatomic) BOOL espEnabled;
@end
EOF

cat > FFConfig.mm <<'EOF'
#import "FFConfig.h"

static FFConfig *_inst;
@implementation FFConfig
+ (instancetype)shared {
    if (!_inst) _inst = [self new];
    return _inst;
}
@end
EOF

cat > FFBarbosa.h <<'EOF'
#pragma once
#include <cstdint>

void FFBarbosaInit(void);
uintptr_t FFBarbosaCurrentMatch(void);
uintptr_t FFBarbosaLocalPlayer(void);
void FFBarbosaGetPlayers(uintptr_t *out, int *count, int max);
int FFBarbosaGetHP(uintptr_t player);
int FFBarbosaGetMaxHP(uintptr_t player);
uintptr_t FFBarbosaTransform(uintptr_t entity);
void FFBarbosaGetPos(uintptr_t entity, float out[3]);
uintptr_t FFBarbosaMainCamera(uintptr_t localPlayer);
EOF

cat > FFBarbosa.mm <<'EOF'
#import "FFBarbosa.h"
#import "FFIL2CPP.h"
#import <Foundation/Foundation.h>

static Il2CppClass *g_playerCls;
static Il2CppClass *g_gameFacadeCls;
static const Il2CppMethod *g_getLocalPlayer;
static const Il2CppMethod *g_currentMatch;
static const Il2CppMethod *g_getCurHP;
static const Il2CppMethod *g_getMaxHP;

void FFBarbosaInit(void) {
    @autoreleasepool {
        g_playerCls = FFClass("COW.GamePlay", "Player");
        if (!g_playerCls) g_playerCls = FFClass("", "Player");
        g_gameFacadeCls = FFClass("", "GameFacade");
        if (g_playerCls) {
            g_getLocalPlayer = il2cpp_class_get_method_from_name(g_playerCls, "CurrentLocalPlayer", 0);
            g_getCurHP = il2cpp_class_get_method_from_name(g_playerCls, "get_CurHP", 0);
            g_getMaxHP = il2cpp_class_get_method_from_name(g_playerCls, "get_MaxHP", 0);
        }
        if (g_gameFacadeCls)
            g_currentMatch = il2cpp_class_get_method_from_name(g_gameFacadeCls, "CurrentMatch", 0);
        NSLog(@"[ffmenu] init player=%p local=%p match=%p hp=%p/%p",
              g_playerCls, g_getLocalPlayer, g_currentMatch, g_getCurHP, g_getMaxHP);
    }
}

uintptr_t FFBarbosaLocalPlayer(void) {
    if (!g_getLocalPlayer) return 0;
    return (uintptr_t)il2cpp_runtime_invoke(g_getLocalPlayer, NULL, NULL, NULL);
}

uintptr_t FFBarbosaCurrentMatch(void) {
    if (!g_currentMatch) return 0;
    return (uintptr_t)il2cpp_runtime_invoke(g_currentMatch, NULL, NULL, NULL);
}

static void collectList(uintptr_t listObj, uintptr_t *out, int *count, int max) {
    if (!listObj || *count >= max) return;
    uintptr_t items = *(uintptr_t *)(listObj + 0x10);
    int size = *(int *)(listObj + 0x18);
    if (!items || size <= 0) return;
    uintptr_t *data = (uintptr_t *)(items + 0x20);
    for (int i = 0; i < size && *count < max; i++) {
        if (data[i]) out[(*count)++] = data[i];
    }
}

void FFBarbosaGetPlayers(uintptr_t *out, int *count, int max) {
    *count = 0;
    uintptr_t match = FFBarbosaCurrentMatch();
    if (!match) return;
    collectList(*(uintptr_t *)(match + 0x158), out, count, max);
    if (*count < max)
        collectList(*(uintptr_t *)(match + 0x160), out, count, max);
}

int FFBarbosaGetHP(uintptr_t player) {
    if (!player || !g_getCurHP) return 0;
    Il2CppObject *r = il2cpp_runtime_invoke(g_getCurHP, (void*)player, NULL, NULL);
    if (!r) return 0;
    int *v = (int*)il2cpp_object_unbox(r);
    return v ? *v : 0;
}

int FFBarbosaGetMaxHP(uintptr_t player) {
    if (!player || !g_getMaxHP) return 100;
    Il2CppObject *r = il2cpp_runtime_invoke(g_getMaxHP, (void*)player, NULL, NULL);
    if (!r) return 100;
    int *v = (int*)il2cpp_object_unbox(r);
    int val = v ? *v : 0;
    return val > 0 ? val : 100;
}

uintptr_t FFBarbosaTransform(uintptr_t entity) {
    if (!entity) return 0;
    return *(uintptr_t *)(entity + 0x58);
}

void FFBarbosaGetPos(uintptr_t entity, float out[3]) {
    out[0]=out[1]=out[2]=0;
    uintptr_t tr = FFBarbosaTransform(entity);
    if (!tr) return;
    Il2CppClass *trCls = FFClass("UnityEngine", "Transform");
    if (!trCls) return;
    const Il2CppMethod *getPos = il2cpp_class_get_method_from_name(trCls, "get_position", 0);
    if (!getPos) return;
    Il2CppObject *o = il2cpp_runtime_invoke(getPos, (void*)tr, NULL, NULL);
    if (o) {
        float *v = (float*)il2cpp_object_unbox(o);
        out[0]=v[0]; out[1]=v[1]; out[2]=v[2];
    }
}

uintptr_t FFBarbosaMainCamera(uintptr_t localPlayer) {
    if (!localPlayer) return 0;
    return *(uintptr_t *)(localPlayer + 0x3E8);
}
EOF
cat > FFKeyBypass.h <<'EOF'
#pragma once
void FFInstallKeyBypass(void);
EOF
cat > FFKeyBypass.mm <<'EOF'
#import "FFKeyBypass.h"
#import "FFIL2CPP.h"
#import <Foundation/Foundation.h>
#include <string.h>

static void keylog(NSString *s) {
    NSString *path = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/ff_keylog.txt"];
    NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
    if (!fh) {
        [[NSFileManager defaultManager] createFileAtPath:path contents:nil attributes:nil];
        fh = [NSFileHandle fileHandleForWritingAtPath:path];
    }
    [fh seekToEndOfFile];
    [fh writeData:[[s stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding]];
    [fh closeFile];
}

typedef void (*InvokeFn)(void* self, void* buffer, int data_offset, int data_size, int error_code, void* extra);
static InvokeFn g_origInvoke = NULL;

static void my_Invoke(void* self, void* buffer, int data_offset, int data_size, int error_code, void* extra) {
    keylog([NSString stringWithFormat:@"Invoke called size=%d err=%d", data_size, error_code]);
    if (buffer && data_size > 0) {
        unsigned char *data = (unsigned char*)buffer + 0x20 + data_offset;
        const char *needle = "BR_ACCOUNT_INVALID_ACTIVATION_CODE";
        int nlen = (int)strlen(needle);
        bool found = false;
        for (int i = 0; i + nlen <= data_size; i++) {
            if (memcmp(data + i, needle, nlen) == 0) { found = true; break; }
        }
        keylog([NSString stringWithFormat:@"Invoke found=%d", found]);
        if (found) {
            data[0] = 'O'; data[1] = 'K';
            data_size = 2;
            error_code = 0;
        }
    }
    if (g_origInvoke) g_origInvoke(self, buffer, data_offset, data_size, error_code, extra);
}

typedef void (*OnDownloadedFn)(void* self, void* data, void* request_ptr, int data_size, int error_code);
static OnDownloadedFn g_origOnDownloaded = NULL;

static void my_OnDownloaded(void* self, void* data, void* request_ptr, int data_size, int error_code) {
    keylog([NSString stringWithFormat:@"OnDownloaded size=%d err=%d", data_size, error_code]);
    if (data && data_size > 0) {
        unsigned char *buf = (unsigned char*)data;
        const char *needle = "BR_ACCOUNT_INVALID_ACTIVATION_CODE";
        int nlen = (int)strlen(needle);
        bool found = false;
        for (int i = 0; i + nlen <= data_size; i++) {
            if (memcmp(buf + i, needle, nlen) == 0) { found = true; break; }
        }
        keylog([NSString stringWithFormat:@"OnDownloaded found=%d", found]);
        if (found) {
            buf[0] = 'O'; buf[1] = 'K';
            data_size = 2;
            error_code = 0;
        }
    }
    if (g_origOnDownloaded) g_origOnDownloaded(self, data, request_ptr, data_size, error_code);
}

void FFInstallKeyBypass(void) {
    keylog(@"FFInstallKeyBypass start");

    Il2CppClass *webCls = FFClass("FFNetwork", "FFWebRequest");
    if (!webCls) webCls = FFClass("", "FFWebRequest");
    if (webCls) {
        const Il2CppMethod *begin = il2cpp_class_get_method_from_name(webCls, "BeginRequest", 3);
        if (begin) {
            const Il2CppType *pt = il2cpp_method_get_param(begin, 1);
            Il2CppClass *cls = pt ? il2cpp_class_from_type(pt) : NULL;
            if (cls) {
                const Il2CppMethod *m = il2cpp_class_get_method_from_name(cls, "Invoke", 5);
                if (m) {
                    void **mp = (void**)m;
                    g_origInvoke = (InvokeFn)(*mp);
                    *mp = (void*)my_Invoke;
                    keylog([NSString stringWithFormat:@"DownloadCallBack hooked orig=%p", g_origInvoke]);
                } else keylog(@"DownloadCallBack Invoke NOT found");
            } else keylog(@"DownloadCallBack class NOT found");
        } else keylog(@"BeginRequest NOT found");
    } else keylog(@"FFWebRequest NOT found");

    Il2CppClass *wrCls = FFClass("FFNetwork", "FFWebRequestWrapper");
    if (!wrCls) wrCls = FFClass("", "FFWebRequestWrapper");
    if (wrCls) {
        const Il2CppMethod *rw = il2cpp_class_get_method_from_name(wrCls, "RequestWebDownload", 4);
        if (rw) {
            const Il2CppType *odpt = il2cpp_method_get_param(rw, 3);
            Il2CppClass *odCls = odpt ? il2cpp_class_from_type(odpt) : NULL;
            if (odCls) {
                const Il2CppMethod *odm = il2cpp_class_get_method_from_name(odCls, "Invoke", 4);
                if (odm) {
                    void **omp = (void**)odm;
                    g_origOnDownloaded = (OnDownloadedFn)(*omp);
                    *omp = (void*)my_OnDownloaded;
                    keylog([NSString stringWithFormat:@"OnDownloaded hooked orig=%p", g_origOnDownloaded]);
                } else keylog(@"OnDownloaded Invoke NOT found");
            } else keylog(@"OnDownloaded class NOT found");
        } else keylog(@"RequestWebDownload NOT found");
    } else keylog(@"FFWebRequestWrapper NOT found");
}
EOF

cat > FFAim.h <<'EOF'
#pragma once
void FFAimTick(void);
EOF

cat > FFAim.mm <<'EOF'
#import "FFAim.h"
#import "FFBarbosa.h"
#import "FFConfig.h"
#import "FFIL2CPP.h"
#import <Foundation/Foundation.h>
#import <math.h>

static const Il2CppMethod *g_getPos;
static const Il2CppMethod *g_getFwd;
static const Il2CppMethod *g_getEuler;
static const Il2CppMethod *g_setEuler;
static Il2CppClass *g_vec3Cls;
static float g_curYaw = 0.0f;
static float g_curPitch = 0.0f;
static bool g_hasAngle = false;

static void ensureMethods(void) {
    if (g_getPos && g_getFwd && g_setEuler && g_vec3Cls) return;
    Il2CppClass *trCls = FFClass("UnityEngine", "Transform");
    if (!trCls) return;
    g_getPos = il2cpp_class_get_method_from_name(trCls, "get_position", 0);
    g_getFwd = il2cpp_class_get_method_from_name(trCls, "get_forward", 0);
    g_getEuler = il2cpp_class_get_method_from_name(trCls, "get_eulerAngles", 0);
    g_setEuler = il2cpp_class_get_method_from_name(trCls, "set_eulerAngles", 1);
    g_vec3Cls = FFClass("UnityEngine", "Vector3");
}

static float lerpAngle(float a, float b, float t) {
    float d = fmodf(b - a + 540.0f, 360.0f) - 180.0f;
    return a + d * t;
}

void FFAimTick(void) {
    if (![FFConfig shared].aimEnabled) return;
    ensureMethods();
    if (!g_getPos || !g_getFwd || !g_setEuler || !g_vec3Cls) return;
    uintptr_t local = FFBarbosaLocalPlayer();
    if (!local) return;
    uintptr_t camTr = FFBarbosaMainCamera(local);
    if (!camTr) return;

    Il2CppObject *pv = il2cpp_runtime_invoke(g_getPos, (void*)camTr, NULL, NULL);
    Il2CppObject *fv = il2cpp_runtime_invoke(g_getFwd, (void*)camTr, NULL, NULL);
    if (!pv || !fv) return;
    float *cp = (float*)il2cpp_object_unbox(pv);
    float *cf = (float*)il2cpp_object_unbox(fv);
    float camPos[3] = { cp[0], cp[1], cp[2] };
    float camFwd[3] = { cf[0], cf[1], cf[2] };

    uintptr_t players[128]; int count = 0;
    FFBarbosaGetPlayers(players, &count, 128);

    uintptr_t best = 0;
    float bestDist = 1e9f, bestYaw = 0, bestPitch = 0;
    for (int i = 0; i < count; i++) {
        uintptr_t p = players[i];
        if (p == local) continue;
        if (FFBarbosaGetHP(p) <= 0) continue;
        float pos[3]; FFBarbosaGetPos(p, pos);
        float target[3] = { pos[0], pos[1] + 1.5f, pos[2] };
        float dx = target[0] - camPos[0];
        float dy = target[1] - camPos[1];
        float dz = target[2] - camPos[2];
        float dist = sqrtf(dx*dx + dy*dy + dz*dz);
        if (dist < 1.0f) continue;
        float dir[3] = { dx/dist, dy/dist, dz/dist };
        float dot = dir[0]*camFwd[0] + dir[1]*camFwd[1] + dir[2]*camFwd[2];
        if (dot < 0.0f) continue;
        float angDeg = acosf(fminf(fmaxf(dot, -1.0f), 1.0f)) * 180.0f / M_PI;
        if (angDeg > 30.0f) continue;
        if (dist < bestDist) {
            bestDist = dist; best = p;
            bestYaw = atan2f(dx, dz) * 180.0f / M_PI;
            bestPitch = -atan2f(dy, sqrtf(dx*dx + dz*dz)) * 180.0f / M_PI;
        }
    }
    if (!best) return;
    if (!g_hasAngle) {
        Il2CppObject *ev = il2cpp_runtime_invoke(g_getEuler, (void*)camTr, NULL, NULL);
        if (ev) {
            float *ep = (float*)il2cpp_object_unbox(ev);
            g_curYaw = ep[1]; g_curPitch = ep[0]; g_hasAngle = true;
        }
    }
    g_curYaw = lerpAngle(g_curYaw, bestYaw, 0.35f);
    g_curPitch = lerpAngle(g_curPitch, bestPitch, 0.35f);
    float euler[3] = { g_curPitch, g_curYaw, 0.0f };
    Il2CppObject *boxed = il2cpp_value_box(g_vec3Cls, euler);
    void *params[1] = { boxed };
    il2cpp_runtime_invoke(g_setEuler, (void*)camTr, params, NULL);
}
EOF

cat > FFESP.h <<'EOF'
#pragma once
void FFESPTick(void);
EOF

cat > FFESP.mm <<'EOF'
#import "FFESP.h"
#import "FFBarbosa.h"
#import "FFConfig.h"
#import "FFIL2CPP.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

@interface FFESPView : UIView
@end
@implementation FFESPView
- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    uintptr_t local = FFBarbosaLocalPlayer();
    if (!local) return;
    uintptr_t camTr = FFBarbosaMainCamera(local);
    if (!camTr) return;
    Il2CppClass *trCls = FFClass("UnityEngine", "Transform");
    const Il2CppMethod *getPos = il2cpp_class_get_method_from_name(trCls, "get_position", 0);
    const Il2CppMethod *getFwd = il2cpp_class_get_method_from_name(trCls, "get_forward", 0);
    if (!getPos || !getFwd) return;
    Il2CppObject *pv = il2cpp_runtime_invoke(getPos, (void*)camTr, NULL, NULL);
    Il2CppObject *fv = il2cpp_runtime_invoke(getFwd, (void*)camTr, NULL, NULL);
    if (!pv || !fv) return;
    float *cp = (float*)il2cpp_object_unbox(pv);
    float *cf = (float*)il2cpp_object_unbox(fv);
    uintptr_t players[128]; int count = 0;
    FFBarbosaGetPlayers(players, &count, 128);
    float W = rect.size.width, H = rect.size.height;
    float fov = 90.0f * M_PI / 180.0f;
    float focal = (H / 2.0f) / tanf(fov / 2.0f);
    CGContextSetLineWidth(ctx, 1.5);
    for (int i = 0; i < count; i++) {
        uintptr_t p = players[i];
        if (p == local) continue;
        int hp = FFBarbosaGetHP(p);
        int maxhp = FFBarbosaGetMaxHP(p);
        if (hp <= 0) continue;
        float pos[3]; FFBarbosaGetPos(p, pos);
        float dx = pos[0] - cp[0], dy = pos[1] - cp[1], dz = pos[2] - cp[2];
        float right[3] = { cf[2], 0, -cf[0] };
        float rlen = sqrtf(right[0]*right[0] + right[2]*right[2]);
        if (rlen < 1e-4f) continue;
        right[0] /= rlen; right[2] /= rlen;
        float up[3] = { cf[1]*right[2]-cf[2]*right[1],
                        cf[2]*right[0]-cf[0]*right[2],
                        cf[0]*right[1]-cf[1]*right[0] };
        float camDist = dx*cf[0] + dy*cf[1] + dz*cf[2];
        if (camDist <= 0.1f) continue;
        float x = dx*right[0] + dy*right[1] + dz*right[2];
        float y = dx*up[0] + dy*up[1] + dz*up[2];
        float sx = W/2 + (x / camDist) * focal;
        float sy = H/2 - (y / camDist) * focal;
        float boxH = (2.0f / camDist) * focal;
        float boxW = boxH * 0.5f;
        CGContextSetStrokeColorWithColor(ctx, [UIColor redColor].CGColor);
        CGContextStrokeRect(ctx, CGRectMake(sx - boxW/2, sy - boxH, boxW, boxH));
        float hpRatio = (float)hp / (float)maxhp;
        CGContextSetFillColorWithColor(ctx, [UIColor greenColor].CGColor);
        CGContextFillRect(ctx, CGRectMake(sx - boxW/2 - 4, sy - boxH*(1-hpRatio), 2, boxH*hpRatio));
    }
}
@end
static UIWindow *g_espWin;
static UIWindowScene *activeScene(void) {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] &&
            s.activationState == UISceneActivationStateForegroundActive) {
            return (UIWindowScene *)s;
        }
    }
    return nil;
}
void FFESPTick(void) {
    if (!g_espWin) {
        UIWindowScene *scene = activeScene();
        if (!scene) return;
        g_espWin = [[UIWindow alloc] initWithWindowScene:scene];
        g_espWin.windowLevel = UIWindowLevelAlert + 1;
        g_espWin.userInteractionEnabled = NO;
        g_espWin.backgroundColor = [UIColor clearColor];
        g_espWin.rootViewController = [UIViewController new];
        g_espWin.rootViewController.view = [FFESPView new];
        g_espWin.hidden = YES;
    }
    if (![FFConfig shared].espEnabled) { g_espWin.hidden = YES; return; }
    g_espWin.hidden = NO;
    [g_espWin.rootViewController.view setNeedsDisplay];
}
EOF

cat > FFMenu.h <<'EOF'
#pragma once
void FFShowMenu(void);
EOF

cat > FFMenu.mm <<'EOF'
#import "FFMenu.h"
#import "FFConfig.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface FFMenuVC : UIViewController
@end
@implementation FFMenuVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];
    UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(20, 80, 300, 250)];
    panel.backgroundColor = [UIColor colorWithWhite:0 alpha:0.85];
    panel.layer.cornerRadius = 12;
    [self.view addSubview:panel];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(16, 12, 260, 30)];
    title.text = @"FF Menu";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:22];
    [panel addSubview:title];
    UILabel *espL = [[UILabel alloc] initWithFrame:CGRectMake(16, 70, 160, 30)];
    espL.text = @"ESP";
    espL.textColor = [UIColor whiteColor];
    espL.font = [UIFont systemFontOfSize:18];
    [panel addSubview:espL];
    UISwitch *espS = [[UISwitch alloc] initWithFrame:CGRectMake(210, 68, 60, 30)];
    espS.on = [FFConfig shared].espEnabled;
    [espS addTarget:self action:@selector(toggleESP:) forControlEvents:UIControlEventValueChanged];
    [panel addSubview:espS];
    UILabel *aimL = [[UILabel alloc] initWithFrame:CGRectMake(16, 118, 160, 30)];
    aimL.text = @"Aimbot";
    aimL.textColor = [UIColor whiteColor];
    aimL.font = [UIFont systemFontOfSize:18];
    [panel addSubview:aimL];
    UISwitch *aimS = [[UISwitch alloc] initWithFrame:CGRectMake(210, 116, 60, 30)];
    aimS.on = [FFConfig shared].aimEnabled;
    [aimS addTarget:self action:@selector(toggleAim:) forControlEvents:UIControlEventValueChanged];
    [panel addSubview:aimS];
    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(16, 185, 120, 40);
    [close setTitle:@"Đóng" forState:UIControlStateNormal];
    [close addTarget:self action:@selector(closeTap) forControlEvents:UIControlEventTouchUpInside];
    [panel addSubview:close];
}
- (void)toggleESP:(UISwitch*)s { [FFConfig shared].espEnabled = s.on; }
- (void)toggleAim:(UISwitch*)s { [FFConfig shared].aimEnabled = s.on; }
- (void)closeTap { [self dismissViewControllerAnimated:YES completion:nil]; }
@end

static UIWindowScene *menuScene(void) {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] &&
            s.activationState == UISceneActivationStateForegroundActive) {
            return (UIWindowScene *)s;
        }
    }
    return nil;
}
static int g_menuRetry = 0;
void FFShowMenu(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindowScene *scene = menuScene();
        if (!scene) {
            if (g_menuRetry++ < 30)
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{ FFShowMenu(); });
            return;
        }
        UIWindow *w = [[UIWindow alloc] initWithWindowScene:scene];
        w.windowLevel = UIWindowLevelAlert + 2;
        FFMenuVC *vc = [FFMenuVC new];
        vc.modalPresentationStyle = UIModalPresentationOverFullScreen;
        w.rootViewController = vc;
        w.hidden = NO;
        UIWindow *keyWin = nil;
        for (UIWindow *win in scene.windows) {
            if (win.isKeyWindow) { keyWin = win; break; }
        }
        if (!keyWin) keyWin = scene.windows.firstObject;
        if (!keyWin || !keyWin.rootViewController) return;
        [keyWin.rootViewController presentViewController:vc animated:NO completion:nil];
    });
}
EOF

cat > Tweak.xm <<'EOF'
#import "FFBarbosa.h"
#import "FFESP.h"
#import "FFAim.h"
#import "FFMenu.h"
#import "FFKeyBypass.h"
#import "FFIL2CPP.h"
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

static void boot(void) {
    for (int i = 0; i < 240 && !FFIL2CPPReady(); i++) usleep(250000);
    if (!FFIL2CPPReady()) {
        NSLog(@"[ffmenu] IL2CPP not ready");
        return;
    }
    usleep(1500000);
    FFBarbosaInit();
    FFInstallKeyBypass();
    FFShowMenu();
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSTimer scheduledTimerWithTimeInterval:1.0/60.0 repeats:YES block:^(NSTimer *t) {
            FFESPTick();
            FFAimTick();
        }];
    });
}

__attribute__((constructor))
static void ff_ctor(void) {
    NSLog(@"[ffmenu] dylib ctor");
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 4*NSEC_PER_SEC),
        dispatch_get_main_queue(), ^{ boot(); });
}
EOF
