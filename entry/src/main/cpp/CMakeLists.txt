# the minimum version of CMake.
cmake_minimum_required(VERSION 3.5.0)
project(MyApplication5)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})

if(DEFINED PACKAGE_FIND_FILE)
    include(${PACKAGE_FIND_FILE})
endif()

include_directories(${NATIVERENDER_ROOT_PATH}
                    ${NATIVERENDER_ROOT_PATH}/include)

# ==================== 原有entry库 ====================
add_library(entry SHARED napi_init.cpp)
target_link_libraries(entry PUBLIC libace_napi.z.so)

# ==================== Spine桥接库 ====================
# 注意：集成spine-cpp后需添加spine源文件列表
# set(SPINE_SOURCES
#     spine/src/spine/Animation.cpp
#     spine/src/spine/AnimationState.cpp
#     spine/src/spine/Atlas.cpp
#     spine/src/spine/AtlasAttachmentLoader.cpp
#     spine/src/spine/Attachment.cpp
#     spine/src/spine/AttachmentLoader.cpp
#     spine/src/spine/Bone.cpp
#     spine/src/spine/BoneData.cpp
#     spine/src/spine/Skeleton.cpp
#     spine/src/spine/SkeletonData.cpp
#     spine/src/spine/SkeletonJson.cpp
#     spine/src/spine/Skin.cpp
#     spine/src/spine/Slot.cpp
#     spine/src/spine/SlotData.cpp
# )
# add_library(spine STATIC ${SPINE_SOURCES})
# target_include_directories(spine PUBLIC ${NATIVERENDER_ROOT_PATH}/spine/include)

add_library(spine_bridge SHARED spine_bridge.cpp)
target_link_libraries(spine_bridge PUBLIC libace_napi.z.so)
# target_link_libraries(spine_bridge PUBLIC spine)