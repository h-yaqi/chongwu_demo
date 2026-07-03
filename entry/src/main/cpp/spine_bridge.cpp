/**
 * 灵核 - Spine NAPI桥接层
 * 提供ArkTS调用Spine运行时的接口
 * 功能：骨架加载、纹理管理、动画播放、点击区域检测
 *
 * 注意：实际Spine C++ Runtime源码需放入 cpp/spine/ 目录
 * 当前为接口占位实现，待集成spine-cpp后补全
 */
#include "napi/native_api.h"
#include <string>
#include <map>

// ==================== 占位：Spine运行时类型 ====================
// 实际项目中 #include <spine/spine.h>

struct SpineContext {
    std::string skeletonId;
    std::string textureUrl;
    std::string currentAnimation;
    bool isPlaying;
    bool loop;
    // spine::Skeleton* skeleton;
    // spine::AnimationState* animationState;
};

static SpineContext g_ctx;

// ==================== NAPI接口实现 ====================

/**
 * 初始化骨架
 * 参数: skeletonId(string), textureUrl(string)
 * 返回: boolean
 */
static napi_value InitSkeleton(napi_env env, napi_callback_info info)
{
    size_t argc = 2;
    napi_value args[2] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

    char skeletonId[256] = {0};
    char textureUrl[512] = {0};
    size_t resultLen = 0;

    napi_get_value_string_utf8(env, args[0], skeletonId, sizeof(skeletonId), &resultLen);
    napi_get_value_string_utf8(env, args[1], textureUrl, sizeof(textureUrl), &resultLen);

    g_ctx.skeletonId = skeletonId;
    g_ctx.textureUrl = textureUrl;
    g_ctx.currentAnimation = "idle";
    g_ctx.isPlaying = false;
    g_ctx.loop = true;

    // TODO: 实际初始化逻辑
    // 1. 加载.atlas文件
    // 2. 创建skeleton
    // 3. 创建AnimationState
    // 4. 设置初始动画为idle

    napi_value result;
    napi_get_boolean(env, true, &result);
    return result;
}

/**
 * 播放动画
 * 参数: animationName(string), loop(boolean)
 * 返回: Promise
 */
static napi_value PlayAnimation(napi_env env, napi_callback_info info)
{
    size_t argc = 2;
    napi_value args[2] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

    char animName[128] = {0};
    size_t resultLen = 0;
    napi_get_value_string_utf8(env, args[0], animName, sizeof(animName), &resultLen);

    bool loop = false;
    napi_get_value_bool(env, args[1], &loop);

    g_ctx.currentAnimation = animName;
    g_ctx.isPlaying = true;
    g_ctx.loop = loop;

    // TODO: 实际动画播放逻辑
    // animationState->setAnimation(0, animName, loop);

    // 返回Promise
    napi_deferred deferred;
    napi_value promise;
    napi_create_promise(env, &deferred, &promise);

    // 模拟异步完成（实际由Spine动画完成回调触发）
    napi_value resolveValue;
    napi_get_boolean(env, true, &resolveValue);
    napi_resolve_deferred(env, deferred, resolveValue);

    return promise;
}

/**
 * 获取当前动画名
 * 返回: string
 */
static napi_value GetCurrentAnimation(napi_env env, napi_callback_info info)
{
    napi_value result;
    napi_create_string_utf8(env, g_ctx.currentAnimation.c_str(),
                            g_ctx.currentAnimation.length(), &result);
    return result;
}

/**
 * 点击区域检测（hitTest）
 * 参数: x(number), y(number)
 * 返回: string ("head" | "body" | "hand" | "")
 */
static napi_value HitTest(napi_env env, napi_callback_info info)
{
    size_t argc = 2;
    napi_value args[2] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

    double x, y;
    napi_get_value_double(env, args[0], &x);
    napi_get_value_double(env, args[1], &y);

    // TODO: 实际Spine hitTest逻辑
    // 根据骨骼边界框判断点击区域
    // 简化实现：按Y坐标比例判断
    std::string part = "";
    if (y < 100) {
        part = "head";
    } else if (y < 200) {
        part = "body";
    } else {
        part = "hand";
    }

    napi_value result;
    napi_create_string_utf8(env, part.c_str(), part.length(), &result);
    return result;
}

/**
 * 换皮（设置新纹理）
 * 参数: textureUrl(string)
 * 返回: boolean
 */
static napi_value SetSkin(napi_env env, napi_callback_info info)
{
    size_t argc = 1;
    napi_value args[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

    char textureUrl[512] = {0};
    size_t resultLen = 0;
    napi_get_value_string_utf8(env, args[0], textureUrl, sizeof(textureUrl), &resultLen);

    g_ctx.textureUrl = textureUrl;

    // TODO: 实际换皮逻辑（配合双缓冲预加载）
    // 1. 预加载新纹理到后台缓冲区
    // 2. 原子切换
    // 3. skeleton->setSkin(newSkin);

    napi_value result;
    napi_get_boolean(env, true, &result);
    return result;
}

/**
 * 释放Spine资源
 */
static napi_value Dispose(napi_env env, napi_callback_info info)
{
    g_ctx.skeletonId = "";
    g_ctx.textureUrl = "";
    g_ctx.currentAnimation = "";
    g_ctx.isPlaying = false;

    // TODO: 释放spine对象
    // delete animationState;
    // delete skeleton;
    // delete atlas;

    napi_value result;
    napi_get_boolean(env, true, &result);
    return result;
}

// ==================== 模块注册 ====================
EXTERN_C_START
static napi_value InitSpineBridge(napi_env env, napi_value exports)
{
    napi_property_descriptor desc[] = {
        { "initSkeleton", nullptr, InitSkeleton, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "playAnimation", nullptr, PlayAnimation, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "getCurrentAnimation", nullptr, GetCurrentAnimation, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "hitTest", nullptr, HitTest, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "setSkin", nullptr, SetSkin, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "dispose", nullptr, Dispose, nullptr, nullptr, nullptr, napi_default, nullptr },
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module spineBridgeModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = InitSpineBridge,
    .nm_modname = "spine_bridge",
    .nm_priv = ((void*)0),
    .reserved = { 0 },
};

extern "C" __attribute__((constructor)) void RegisterSpineBridgeModule(void)
{
    napi_module_register(&spineBridgeModule);
}
