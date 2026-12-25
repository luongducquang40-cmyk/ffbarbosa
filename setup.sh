#!/bin/bash
set -e

cat > Makefile <<'EOF'
TARGET := iphone:clang:latest:15.0
ARCHS := arm64
INSTALL_TARGET_PROCESSES := Barbosa

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := ffbarbosa
ffbarbosa_FILES := Tweak.xm FFIL2CPP.mm FFConfig.mm FFBarbosa.mm FFAim.mm FFESP.mm FFMenu.mm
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

cat > FFAim.h <<'EOF'
#pragma once
void FFAimTick(void);
EOF

cat > FFAim.mm <<'EOF'
#import "FFAim.h"
void FFAimTick(void) {}
EOF

cat > FFESP.h <<'EOF'
#pragma once
void FFESPTick(void);
EOF

cat > FFESP.mm <<'EOF'
#import "FFESP.h"
void FFESPTick(void) {}
EOF

cat > FFMenu.h <<'EOF'
#pragma once
void FFShowMenu(void);
EOF

cat > FFMenu.mm <<'EOF'
#import "FFMenu.h"
void FFShowMenu(void) {}
EOF

cat > Tweak.xm <<'EOF'
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <substrate.h>

static void showTest(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindowScene *scene = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]] &&
                s.activationState == UISceneActivationStateForegroundActive) {
                scene = (UIWindowScene *)s; break;
            }
        }
        if (!scene) {
            NSLog(@"[ffmenu] no active scene yet");
            return;
        }
        UIWindow *w = [[UIWindow alloc] initWithWindowScene:scene];
        w.windowLevel = UIWindowLevelAlert + 10;
        w.rootViewController = [UIViewController new];
        w.hidden = NO;
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(40, 120, 300, 80)];
        l.text = @"FF dylib loaded OK";
        l.textColor = [UIColor redColor];
        l.backgroundColor = [UIColor whiteColor];
        l.font = [UIFont boldSystemFontOfSize:20];
        [w.rootViewController.view addSubview:l];
        NSLog(@"[ffmenu] test window shown");
    });
}

%ctor {
    NSLog(@"[ffmenu] ctor loaded");
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2*NSEC_PER_SEC),
        dispatch_get_main_queue(), ^{ showTest(); });
}
EOF
