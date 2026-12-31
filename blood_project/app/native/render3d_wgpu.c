// Cross-platform Real-Time 3D PBR Renderer for FREEPORT VECTOR V4 (Pure Blood 0.0.23).
// Runs identically on Windows (D3D12/Vulkan via wgpu-native v29) and Linux (Vulkan via wgpu-native v29).
// Features: 1024x1024 PCF Shadow Maps, Cook-Torrance GGX PBR (Albedo + Normal + ORM Texture Arrays),
// 16 Real-Time Dynamic Point Lights, Deep-Space Nebula + Starfield Skybox, Additive Glow/Laser VFX,
// and exact camera screen-ray unprojection for pixel-accurate 3D mouse picking.
#ifndef _WIN32
#define _POSIX_C_SOURCE 200809L
#include <time.h>
#else
#include <windows.h>
#endif

#include <math.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <webgpu/webgpu.h>
#include <webgpu/wgpu.h>

#include "meshes_3d.h"
#include "shaders_3d.h"

#define FV_TEX_SLOTS 24u
#define FV_TEX_DIM 512u
#define FV_SHADOW_DIM 1024u
#define FV_MAX_LIGHTS 16u
#define FV_MAX_OPAQUE 2048u
#define FV_MAX_VFX 768u
#define FV_MAX_INSTS (FV_MAX_OPAQUE + FV_MAX_VFX)

// Instance flags packed into uv_mat_flags.w
#define FV_FLAG_NO_SHADOW_CAST 1u
#define FV_FLAG_NO_SHADOW_RECV 2u
#define FV_FLAG_VFX_RADIAL     4u
#define FV_FLAG_VFX_BEAM       8u
#define FV_FLAG_ADDITIVE       16u

typedef struct {
    float pos_rad[4];
    float col_int[4];
} FvGpuLight;

typedef struct {
    float view_proj[16];
    float inv_view_proj[16];
    float light_vp[16];
    float eye_time[4];
    float sun_dir_mode[4];
    float sun_col_pad[4];
    float amb_col_nlights[4];
    FvGpuLight lights[FV_MAX_LIGHTS];
} FvFrameUniforms;

typedef struct {
    float m0[4], m1[4], m2[4], m3[4];
    float tint[4];
    float emissive[4];
    float uv_mat_flags[4];
    float pbr_rim[4];
} FvGpuInstance;

typedef struct {
    uint32_t mesh_id;
    FvGpuInstance data;
} FvPendingInst;

typedef struct {
    bool ready;
    uint32_t width, height;
    uint32_t bytes_per_row;
    uint64_t last_frame_us;

    WGPUInstance instance;
    WGPUAdapter adapter;
    WGPUDevice device;
    WGPUQueue queue;

    WGPUBuffer vbuf, ibuf, ubuf, inst_buf, readback_buf;
    WGPUTexture color_tex, depth_tex, shadow_tex;
    WGPUTextureView color_view, depth_view, shadow_view;
    WGPUTexture albedo_arr, normal_arr, orm_arr;
    WGPUTextureView albedo_view, normal_view, orm_view;
    WGPUSampler samp_lin, samp_shadow;

    WGPUBindGroupLayout bgl, bgl_shadow;
    WGPUBindGroup bg, bg_shadow;
    WGPUPipelineLayout pl, pl_shadow;
    WGPURenderPipeline pso_shadow, pso_sky, pso_pbr, pso_vfx;

    FvMeshBank bank;
    FvFrameUniforms uni;
    float cam_eye[3], cam_tgt[3];
    float sun_dir[3], shadow_span;
    uint32_t n_lights;

    FvPendingInst opaque_q[FV_MAX_OPAQUE];
    uint32_t n_opaque;
    FvPendingInst vfx_q[FV_MAX_VFX];
    uint32_t n_vfx;
    FvGpuInstance sorted_buf[FV_MAX_INSTS];
} FvR3D;

static FvR3D g_r3d;

static uint64_t now_us(void) {
#ifdef _WIN32
    static LARGE_INTEGER freq = {0};
    if (freq.QuadPart == 0) QueryPerformanceFrequency(&freq);
    LARGE_INTEGER c;
    QueryPerformanceCounter(&c);
    return (uint64_t)((c.QuadPart * 1000000LL) / (freq.QuadPart ? freq.QuadPart : 1LL));
#else
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000000ULL + (uint64_t)(ts.tv_nsec / 1000L);
#endif
}

// ---------- Column-major 4x4 matrix math (matches WGSL mat4x4) ----------
static void mat4_mul(float out[16], const float a[16], const float b[16]) {
    float r[16];
    for (int c = 0; c < 4; c++) {
        for (int row = 0; row < 4; row++) {
            r[c * 4 + row] =
                a[0 * 4 + row] * b[c * 4 + 0] +
                a[1 * 4 + row] * b[c * 4 + 1] +
                a[2 * 4 + row] * b[c * 4 + 2] +
                a[3 * 4 + row] * b[c * 4 + 3];
        }
    }
    memcpy(out, r, sizeof(r));
}

static bool mat4_inv(float inv_out[16], const float m[16]) {
    float inv[16];
    inv[0]  =  m[5]*m[10]*m[15] - m[5]*m[11]*m[14] - m[9]*m[6]*m[15] + m[9]*m[7]*m[14] + m[13]*m[6]*m[11] - m[13]*m[7]*m[10];
    inv[4]  = -m[4]*m[10]*m[15] + m[4]*m[11]*m[14] + m[8]*m[6]*m[15] - m[8]*m[7]*m[14] - m[12]*m[6]*m[11] + m[12]*m[7]*m[10];
    inv[8]  =  m[4]*m[9]*m[15]  - m[4]*m[11]*m[13] - m[8]*m[5]*m[15] + m[8]*m[7]*m[13] + m[12]*m[5]*m[11] - m[12]*m[7]*m[9];
    inv[12] = -m[4]*m[9]*m[14]  + m[4]*m[10]*m[13] + m[8]*m[5]*m[14] - m[8]*m[6]*m[13] - m[12]*m[5]*m[10] + m[12]*m[6]*m[9];
    inv[1]  = -m[1]*m[10]*m[15] + m[1]*m[11]*m[14] + m[9]*m[2]*m[15] - m[9]*m[3]*m[14] - m[13]*m[2]*m[11] + m[13]*m[3]*m[10];
    inv[5]  =  m[0]*m[10]*m[15] - m[0]*m[11]*m[14] - m[8]*m[2]*m[15] + m[8]*m[3]*m[14] + m[12]*m[2]*m[11] - m[12]*m[3]*m[10];
    inv[9]  = -m[0]*m[9]*m[15]  + m[0]*m[11]*m[13] + m[8]*m[1]*m[15] - m[8]*m[3]*m[13] - m[12]*m[1]*m[11] + m[12]*m[3]*m[9];
    inv[13] =  m[0]*m[9]*m[14]  - m[0]*m[10]*m[13] - m[8]*m[1]*m[14] + m[8]*m[2]*m[13] + m[12]*m[1]*m[10] - m[12]*m[2]*m[9];
    inv[2]  =  m[1]*m[6]*m[15]  - m[1]*m[7]*m[14]  - m[5]*m[2]*m[15] + m[5]*m[3]*m[14] + m[13]*m[2]*m[7]  - m[13]*m[3]*m[6];
    inv[6]  = -m[0]*m[6]*m[15]  + m[0]*m[7]*m[14]  + m[4]*m[2]*m[15] - m[4]*m[3]*m[14] - m[12]*m[2]*m[7]  + m[12]*m[3]*m[6];
    inv[10] =  m[0]*m[5]*m[15]  - m[0]*m[7]*m[13]  - m[4]*m[1]*m[15] + m[4]*m[3]*m[13] + m[12]*m[1]*m[7]  - m[12]*m[3]*m[5];
    inv[14] = -m[0]*m[5]*m[14]  + m[0]*m[6]*m[13]  + m[4]*m[1]*m[14] - m[4]*m[2]*m[13] - m[12]*m[1]*m[6]  + m[12]*m[2]*m[5];
    inv[3]  = -m[1]*m[6]*m[11]  + m[1]*m[7]*m[10]  + m[5]*m[2]*m[11] - m[5]*m[3]*m[10] - m[9]*m[2]*m[7]   + m[9]*m[3]*m[6];
    inv[7]  =  m[0]*m[6]*m[11]  - m[0]*m[7]*m[10]  - m[4]*m[2]*m[11] + m[4]*m[3]*m[10] + m[8]*m[2]*m[7]   - m[8]*m[3]*m[6];
    inv[11] = -m[0]*m[5]*m[11]  + m[0]*m[7]*m[9]   + m[4]*m[1]*m[11] - m[4]*m[3]*m[9]  - m[8]*m[1]*m[7]   + m[8]*m[3]*m[5];
    inv[15] =  m[0]*m[5]*m[10]  - m[0]*m[6]*m[9]   - m[4]*m[1]*m[10] + m[4]*m[2]*m[9]  + m[8]*m[1]*m[6]   - m[8]*m[2]*m[5];
    float det = m[0]*inv[0] + m[1]*inv[4] + m[2]*inv[8] + m[3]*inv[12];
    if (fabsf(det) < 1e-12f) return false;
    float id = 1.0f / det;
    for (int i = 0; i < 16; i++) inv_out[i] = inv[i] * id;
    return true;
}

static void mat4_look_at(float out[16], const float eye[3], const float tgt[3]) {
    float fx = tgt[0] - eye[0], fy = tgt[1] - eye[1], fz = tgt[2] - eye[2];
    float fl = sqrtf(fx*fx + fy*fy + fz*fz);
    if (fl < 1e-5f) { fx = 0; fy = 0; fz = -1; fl = 1; }
    fx /= fl; fy /= fl; fz /= fl;
    float ux = 0.0f, uy = 1.0f, uz = 0.0f;
    if (fabsf(fy) > 0.992f) { ux = 0.0f; uy = 0.0f; uz = -1.0f; }
    float sx = fy*uz - fz*uy, sy = fz*ux - fx*uz, sz = fx*uy - fy*ux;
    float sl = sqrtf(sx*sx + sy*sy + sz*sz);
    if (sl < 1e-5f) { sx = 1; sy = 0; sz = 0; sl = 1; }
    sx /= sl; sy /= sl; sz /= sl;
    ux = sy*fz - sz*fy; uy = sz*fx - sx*fz; uz = sx*fy - sy*fx;
    out[0] = sx;  out[4] = sy;  out[8]  = sz;  out[12] = -(sx*eye[0] + sy*eye[1] + sz*eye[2]);
    out[1] = ux;  out[5] = uy;  out[9]  = uz;  out[13] = -(ux*eye[0] + uy*eye[1] + uz*eye[2]);
    out[2] = -fx; out[6] = -fy; out[10] = -fz; out[14] =  (fx*eye[0] + fy*eye[1] + fz*eye[2]);
    out[3] = 0;   out[7] = 0;   out[11] = 0;   out[15] = 1;
}

static void mat4_persp_zo(float out[16], float fov_deg, float aspect, float zn, float zf) {
    memset(out, 0, 16 * sizeof(float));
    float f = 1.0f / tanf(fov_deg * 0.5f * 3.1415926535f / 180.0f);
    out[0] = f / aspect;
    out[5] = f;
    out[10] = zf / (zn - zf);
    out[11] = -1.0f;
    out[14] = (zf * zn) / (zn - zf);
}

static void mat4_ortho_zo(float out[16], float half_w, float half_h, float zn, float zf) {
    memset(out, 0, 16 * sizeof(float));
    out[0] = 1.0f / half_w;
    out[5] = 1.0f / half_h;
    out[10] = 1.0f / (zn - zf);
    out[14] = zn / (zn - zf);
    out[15] = 1.0f;
}

static void mat4_trs_quat(FvGpuInstance *inst, float px, float py, float pz,
                          float qx, float qy, float qz, float qw,
                          float sx, float sy, float sz) {
    float ql = sqrtf(qx*qx + qy*qy + qz*qz + qw*qw);
    if (ql < 1e-6f) { qx = 0; qy = 0; qz = 0; qw = 1; }
    else { qx /= ql; qy /= ql; qz /= ql; qw /= ql; }
    float xx = qx*qx, yy = qy*qy, zz = qz*qz;
    float xy = qx*qy, xz = qx*qz, yz = qy*qz;
    float wx = qw*qx, wy = qw*qy, wz = qw*qz;
    inst->m0[0] = (1.0f - 2.0f*(yy + zz)) * sx;
    inst->m0[1] = (2.0f*(xy + wz)) * sx;
    inst->m0[2] = (2.0f*(xz - wy)) * sx;
    inst->m0[3] = 0.0f;
    inst->m1[0] = (2.0f*(xy - wz)) * sy;
    inst->m1[1] = (1.0f - 2.0f*(xx + zz)) * sy;
    inst->m1[2] = (2.0f*(yz + wx)) * sy;
    inst->m1[3] = 0.0f;
    inst->m2[0] = (2.0f*(xz + wy)) * sz;
    inst->m2[1] = (2.0f*(yz - wx)) * sz;
    inst->m2[2] = (1.0f - 2.0f*(xx + yy)) * sz;
    inst->m2[3] = 0.0f;
    inst->m3[0] = px; inst->m3[1] = py; inst->m3[2] = pz; inst->m3[3] = 1.0f;
}

// ---------- wgpu-native v29 async callbacks ----------
typedef struct { atomic_bool done; bool ok; WGPUAdapter a; WGPUDevice d; } FvWgpuWait;

static void cb_adapter(WGPURequestAdapterStatus st, WGPUAdapter a, WGPUStringView msg, void *u1, void *u2) {
    (void)msg; (void)u2;
    FvWgpuWait *w = (FvWgpuWait *)u1;
    w->a = a;
    w->ok = (st == WGPURequestAdapterStatus_Success && a != NULL);
    atomic_store_explicit(&w->done, true, memory_order_release);
}
static void cb_device(WGPURequestDeviceStatus st, WGPUDevice d, WGPUStringView msg, void *u1, void *u2) {
    (void)msg; (void)u2;
    FvWgpuWait *w = (FvWgpuWait *)u1;
    w->d = d;
    w->ok = (st == WGPURequestDeviceStatus_Success && d != NULL);
    atomic_store_explicit(&w->done, true, memory_order_release);
}
static void cb_map(WGPUMapAsyncStatus st, WGPUStringView msg, void *u1, void *u2) {
    (void)msg; (void)u2;
    FvWgpuWait *w = (FvWgpuWait *)u1;
    w->ok = (st == WGPUMapAsyncStatus_Success);
    atomic_store_explicit(&w->done, true, memory_order_release);
}
static void cb_uncaptured(WGPUDevice const *dev, WGPUErrorType type, WGPUStringView msg, void *u1, void *u2) {
    (void)dev; (void)u1; (void)u2;
    if (type == WGPUErrorType_NoError) return;
    size_t n = msg.data ? (msg.length == WGPU_STRLEN ? strlen(msg.data) : msg.length) : 0;
    fprintf(stderr, "[fv_r3d wgpu error %u] %.*s\n", (unsigned)type, (int)(n < 512 ? n : 512), msg.data ? msg.data : "");
}

static void upload_tex_layer(WGPUTexture tex, uint32_t layer, const uint8_t *rgba, uint32_t sw, uint32_t sh) {
    uint8_t *buf = NULL;
    const uint8_t *src = rgba;
    if (sw != FV_TEX_DIM || sh != FV_TEX_DIM) {
        buf = (uint8_t *)malloc((size_t)FV_TEX_DIM * FV_TEX_DIM * 4u);
        if (!buf) return;
        for (uint32_t y = 0; y < FV_TEX_DIM; y++) {
            uint32_t sy = (y * sh) / FV_TEX_DIM;
            for (uint32_t x = 0; x < FV_TEX_DIM; x++) {
                uint32_t sx = (x * sw) / FV_TEX_DIM;
                memcpy(buf + ((size_t)y * FV_TEX_DIM + x) * 4u, rgba + ((size_t)sy * sw + sx) * 4u, 4u);
            }
        }
        src = buf;
    }
    WGPUTexelCopyTextureInfo dst = WGPU_TEXEL_COPY_TEXTURE_INFO_INIT;
    dst.texture = tex;
    dst.origin = (WGPUOrigin3D){0u, 0u, layer};
    WGPUTexelCopyBufferLayout lay = WGPU_TEXEL_COPY_BUFFER_LAYOUT_INIT;
    lay.bytesPerRow = FV_TEX_DIM * 4u;
    lay.rowsPerImage = FV_TEX_DIM;
    WGPUExtent3D ext = {FV_TEX_DIM, FV_TEX_DIM, 1u};
    wgpuQueueWriteTexture(g_r3d.queue, &dst, src, (size_t)FV_TEX_DIM * FV_TEX_DIM * 4u, &lay, &ext);
    free(buf);
}

static void init_default_materials(void) {
    uint8_t *alb = (uint8_t *)malloc((size_t)FV_TEX_DIM * FV_TEX_DIM * 4u);
    uint8_t *nrm = (uint8_t *)malloc((size_t)FV_TEX_DIM * FV_TEX_DIM * 4u);
    uint8_t *orm = (uint8_t *)malloc((size_t)FV_TEX_DIM * FV_TEX_DIM * 4u);
    if (!alb || !nrm || !orm) { free(alb); free(nrm); free(orm); return; }
    for (uint32_t y = 0; y < FV_TEX_DIM; y++) {
        for (uint32_t x = 0; x < FV_TEX_DIM; x++) {
            size_t o = ((size_t)y * FV_TEX_DIM + x) * 4u;
            bool seam = (x % 64u < 2u || y % 64u < 2u);
            uint8_t base = seam ? 92u : 184u;
            alb[o+0]=base; alb[o+1]=(uint8_t)(base+6u); alb[o+2]=(uint8_t)(base+12u); alb[o+3]=255u;
            nrm[o+0]=128u; nrm[o+1]=128u; nrm[o+2]=255u; nrm[o+3]=255u;
            orm[o+0]=seam ? 160u : 245u; orm[o+1]=135u; orm[o+2]=120u; orm[o+3]=0u;
        }
    }
    for (uint32_t s = 0; s < FV_TEX_SLOTS; s++) {
        upload_tex_layer(g_r3d.albedo_arr, s, alb, FV_TEX_DIM, FV_TEX_DIM);
        upload_tex_layer(g_r3d.normal_arr, s, nrm, FV_TEX_DIM, FV_TEX_DIM);
        upload_tex_layer(g_r3d.orm_arr, s, orm, FV_TEX_DIM, FV_TEX_DIM);
    }
    free(alb); free(nrm); free(orm);
}

// ---------- Exported FFI API (`fv_r3d_*`) ----------
void fv_r3d_shutdown(void);

uint32_t fv_r3d_init(uint32_t w, uint32_t h) {
    if (g_r3d.ready && g_r3d.width == w && g_r3d.height == h) return 1u;
    if (g_r3d.ready) fv_r3d_shutdown();
    memset(&g_r3d, 0, sizeof(g_r3d));
    if (w < 64u || h < 64u || w > 3840u || h > 2160u) return 0u;
    g_r3d.width = w;
    g_r3d.height = h;
    g_r3d.bytes_per_row = ((w * 4u) + 255u) & ~255u;

    WGPUInstanceDescriptor idesc = WGPU_INSTANCE_DESCRIPTOR_INIT;
    g_r3d.instance = wgpuCreateInstance(&idesc);
    if (!g_r3d.instance) return 0u;

    WGPURequestAdapterOptions aopt = WGPU_REQUEST_ADAPTER_OPTIONS_INIT;
    aopt.powerPreference = WGPUPowerPreference_HighPerformance;
    FvWgpuWait wa = {0};
    WGPURequestAdapterCallbackInfo acb = WGPU_REQUEST_ADAPTER_CALLBACK_INFO_INIT;
    acb.mode = WGPUCallbackMode_AllowSpontaneous;
    acb.callback = cb_adapter; acb.userdata1 = &wa;
    wgpuInstanceRequestAdapter(g_r3d.instance, &aopt, acb);
    while (!atomic_load_explicit(&wa.done, memory_order_acquire)) wgpuInstanceProcessEvents(g_r3d.instance);
    if (!wa.ok) { fv_r3d_shutdown(); return 0u; }
    g_r3d.adapter = wa.a;

    WGPUDeviceDescriptor ddesc = WGPU_DEVICE_DESCRIPTOR_INIT;
    ddesc.uncapturedErrorCallbackInfo.callback = cb_uncaptured;
    FvWgpuWait wd = {0};
    WGPURequestDeviceCallbackInfo dcb = WGPU_REQUEST_DEVICE_CALLBACK_INFO_INIT;
    dcb.mode = WGPUCallbackMode_AllowSpontaneous;
    dcb.callback = cb_device; dcb.userdata1 = &wd;
    wgpuAdapterRequestDevice(g_r3d.adapter, &ddesc, dcb);
    while (!atomic_load_explicit(&wd.done, memory_order_acquire)) wgpuInstanceProcessEvents(g_r3d.instance);
    if (!wd.ok) { fv_r3d_shutdown(); return 0u; }
    g_r3d.device = wd.d;
    g_r3d.queue = wgpuDeviceGetQueue(g_r3d.device);

    // Build procedural 3D meshes & upload vertex/index buffers
    mb_build_all(&g_r3d.bank);
    WGPUBufferDescriptor vbd = WGPU_BUFFER_DESCRIPTOR_INIT;
    vbd.size = (uint64_t)g_r3d.bank.vlen * sizeof(FvVert3D);
    vbd.usage = WGPUBufferUsage_Vertex | WGPUBufferUsage_CopyDst;
    g_r3d.vbuf = wgpuDeviceCreateBuffer(g_r3d.device, &vbd);
    wgpuQueueWriteBuffer(g_r3d.queue, g_r3d.vbuf, 0, g_r3d.bank.verts, (size_t)vbd.size);

    WGPUBufferDescriptor ibd = WGPU_BUFFER_DESCRIPTOR_INIT;
    ibd.size = (uint64_t)g_r3d.bank.ilen * sizeof(uint32_t);
    ibd.usage = WGPUBufferUsage_Index | WGPUBufferUsage_CopyDst;
    g_r3d.ibuf = wgpuDeviceCreateBuffer(g_r3d.device, &ibd);
    wgpuQueueWriteBuffer(g_r3d.queue, g_r3d.ibuf, 0, g_r3d.bank.idxs, (size_t)ibd.size);

    WGPUBufferDescriptor ubd = WGPU_BUFFER_DESCRIPTOR_INIT;
    ubd.size = sizeof(FvFrameUniforms);
    ubd.usage = WGPUBufferUsage_Uniform | WGPUBufferUsage_CopyDst;
    g_r3d.ubuf = wgpuDeviceCreateBuffer(g_r3d.device, &ubd);

    WGPUBufferDescriptor sbd = WGPU_BUFFER_DESCRIPTOR_INIT;
    sbd.size = (uint64_t)FV_MAX_INSTS * sizeof(FvGpuInstance);
    sbd.usage = WGPUBufferUsage_Storage | WGPUBufferUsage_CopyDst;
    g_r3d.inst_buf = wgpuDeviceCreateBuffer(g_r3d.device, &sbd);

    WGPUBufferDescriptor rbd = WGPU_BUFFER_DESCRIPTOR_INIT;
    rbd.size = (uint64_t)g_r3d.bytes_per_row * (uint64_t)h;
    rbd.usage = WGPUBufferUsage_CopyDst | WGPUBufferUsage_MapRead;
    g_r3d.readback_buf = wgpuDeviceCreateBuffer(g_r3d.device, &rbd);

    // Offscreen render targets (color + depth + 1024x1024 shadow depth)
    WGPUTextureDescriptor td = WGPU_TEXTURE_DESCRIPTOR_INIT;
    td.size = (WGPUExtent3D){w, h, 1u};
    td.format = WGPUTextureFormat_RGBA8Unorm;
    td.usage = WGPUTextureUsage_RenderAttachment | WGPUTextureUsage_CopySrc;
    g_r3d.color_tex = wgpuDeviceCreateTexture(g_r3d.device, &td);
    g_r3d.color_view = wgpuTextureCreateView(g_r3d.color_tex, NULL);

    td.format = WGPUTextureFormat_Depth32Float;
    td.usage = WGPUTextureUsage_RenderAttachment;
    g_r3d.depth_tex = wgpuDeviceCreateTexture(g_r3d.device, &td);
    g_r3d.depth_view = wgpuTextureCreateView(g_r3d.depth_tex, NULL);

    td.size = (WGPUExtent3D){FV_SHADOW_DIM, FV_SHADOW_DIM, 1u};
    td.format = WGPUTextureFormat_Depth32Float;
    td.usage = WGPUTextureUsage_RenderAttachment | WGPUTextureUsage_TextureBinding;
    g_r3d.shadow_tex = wgpuDeviceCreateTexture(g_r3d.device, &td);
    g_r3d.shadow_view = wgpuTextureCreateView(g_r3d.shadow_tex, NULL);

    // 24-slot 512x512 PBR Texture Arrays (Albedo sRGB, Normal, ORM)
    WGPUTextureDescriptor atd = WGPU_TEXTURE_DESCRIPTOR_INIT;
    atd.dimension = WGPUTextureDimension_2D;
    atd.size = (WGPUExtent3D){FV_TEX_DIM, FV_TEX_DIM, FV_TEX_SLOTS};
    atd.usage = WGPUTextureUsage_TextureBinding | WGPUTextureUsage_CopyDst;
    atd.format = WGPUTextureFormat_RGBA8UnormSrgb;
    g_r3d.albedo_arr = wgpuDeviceCreateTexture(g_r3d.device, &atd);
    atd.format = WGPUTextureFormat_RGBA8Unorm;
    g_r3d.normal_arr = wgpuDeviceCreateTexture(g_r3d.device, &atd);
    g_r3d.orm_arr = wgpuDeviceCreateTexture(g_r3d.device, &atd);

    WGPUTextureViewDescriptor avd = WGPU_TEXTURE_VIEW_DESCRIPTOR_INIT;
    avd.dimension = WGPUTextureViewDimension_2DArray;
    avd.arrayLayerCount = FV_TEX_SLOTS;
    avd.mipLevelCount = 1u;
    g_r3d.albedo_view = wgpuTextureCreateView(g_r3d.albedo_arr, &avd);
    g_r3d.normal_view = wgpuTextureCreateView(g_r3d.normal_arr, &avd);
    g_r3d.orm_view = wgpuTextureCreateView(g_r3d.orm_arr, &avd);
    init_default_materials();

    WGPUSamplerDescriptor sd = WGPU_SAMPLER_DESCRIPTOR_INIT;
    sd.addressModeU = WGPUAddressMode_Repeat;
    sd.addressModeV = WGPUAddressMode_Repeat;
    sd.magFilter = WGPUFilterMode_Linear;
    sd.minFilter = WGPUFilterMode_Linear;
    g_r3d.samp_lin = wgpuDeviceCreateSampler(g_r3d.device, &sd);

    WGPUSamplerDescriptor ssd = WGPU_SAMPLER_DESCRIPTOR_INIT;
    ssd.addressModeU = WGPUAddressMode_ClampToEdge;
    ssd.addressModeV = WGPUAddressMode_ClampToEdge;
    ssd.magFilter = WGPUFilterMode_Linear;
    ssd.minFilter = WGPUFilterMode_Linear;
    ssd.compare = WGPUCompareFunction_LessEqual;
    g_r3d.samp_shadow = wgpuDeviceCreateSampler(g_r3d.device, &ssd);

    // Unified Group 0 Bind Group Layout (8 bindings)
    WGPUBindGroupLayoutEntry bge[8];
    for (int i = 0; i < 8; i++) bge[i] = WGPU_BIND_GROUP_LAYOUT_ENTRY_INIT;
    bge[0].binding = 0; bge[0].visibility = WGPUShaderStage_Vertex | WGPUShaderStage_Fragment; bge[0].buffer.type = WGPUBufferBindingType_Uniform;
    bge[1].binding = 1; bge[1].visibility = WGPUShaderStage_Vertex | WGPUShaderStage_Fragment; bge[1].buffer.type = WGPUBufferBindingType_ReadOnlyStorage;
    bge[2].binding = 2; bge[2].visibility = WGPUShaderStage_Fragment; bge[2].texture.sampleType = WGPUTextureSampleType_Float; bge[2].texture.viewDimension = WGPUTextureViewDimension_2DArray;
    bge[3].binding = 3; bge[3].visibility = WGPUShaderStage_Fragment; bge[3].texture.sampleType = WGPUTextureSampleType_Float; bge[3].texture.viewDimension = WGPUTextureViewDimension_2DArray;
    bge[4].binding = 4; bge[4].visibility = WGPUShaderStage_Fragment; bge[4].texture.sampleType = WGPUTextureSampleType_Float; bge[4].texture.viewDimension = WGPUTextureViewDimension_2DArray;
    bge[5].binding = 5; bge[5].visibility = WGPUShaderStage_Fragment; bge[5].sampler.type = WGPUSamplerBindingType_Filtering;
    bge[6].binding = 6; bge[6].visibility = WGPUShaderStage_Fragment; bge[6].texture.sampleType = WGPUTextureSampleType_Depth; bge[6].texture.viewDimension = WGPUTextureViewDimension_2D;
    bge[7].binding = 7; bge[7].visibility = WGPUShaderStage_Fragment; bge[7].sampler.type = WGPUSamplerBindingType_Comparison;

    WGPUBindGroupLayoutDescriptor bgld = WGPU_BIND_GROUP_LAYOUT_DESCRIPTOR_INIT;
    bgld.entryCount = 8u; bgld.entries = bge;
    g_r3d.bgl = wgpuDeviceCreateBindGroupLayout(g_r3d.device, &bgld);

    WGPUBindGroupEntry bg_ent[8];
    for (int i = 0; i < 8; i++) bg_ent[i] = WGPU_BIND_GROUP_ENTRY_INIT;
    bg_ent[0].binding = 0; bg_ent[0].buffer = g_r3d.ubuf; bg_ent[0].size = sizeof(FvFrameUniforms);
    bg_ent[1].binding = 1; bg_ent[1].buffer = g_r3d.inst_buf; bg_ent[1].size = (uint64_t)FV_MAX_INSTS * sizeof(FvGpuInstance);
    bg_ent[2].binding = 2; bg_ent[2].textureView = g_r3d.albedo_view;
    bg_ent[3].binding = 3; bg_ent[3].textureView = g_r3d.normal_view;
    bg_ent[4].binding = 4; bg_ent[4].textureView = g_r3d.orm_view;
    bg_ent[5].binding = 5; bg_ent[5].sampler = g_r3d.samp_lin;
    bg_ent[6].binding = 6; bg_ent[6].textureView = g_r3d.shadow_view;
    bg_ent[7].binding = 7; bg_ent[7].sampler = g_r3d.samp_shadow;

    WGPUBindGroupDescriptor bgd = WGPU_BIND_GROUP_DESCRIPTOR_INIT;
    bgd.layout = g_r3d.bgl; bgd.entryCount = 8u; bgd.entries = bg_ent;
    g_r3d.bg = wgpuDeviceCreateBindGroup(g_r3d.device, &bgd);

    WGPUPipelineLayoutDescriptor pld = WGPU_PIPELINE_LAYOUT_DESCRIPTOR_INIT;
    pld.bindGroupLayoutCount = 1u; pld.bindGroupLayouts = &g_r3d.bgl;
    g_r3d.pl = wgpuDeviceCreatePipelineLayout(g_r3d.device, &pld);

    // Separate 2-binding layout for Shadow Pass (avoids binding shadow_tex while writing it!)
    WGPUBindGroupLayoutDescriptor sbld = WGPU_BIND_GROUP_LAYOUT_DESCRIPTOR_INIT;
    sbld.entryCount = 2u; sbld.entries = bge;
    g_r3d.bgl_shadow = wgpuDeviceCreateBindGroupLayout(g_r3d.device, &sbld);
    WGPUBindGroupDescriptor sbgd = WGPU_BIND_GROUP_DESCRIPTOR_INIT;
    sbgd.layout = g_r3d.bgl_shadow; sbgd.entryCount = 2u; sbgd.entries = bg_ent;
    g_r3d.bg_shadow = wgpuDeviceCreateBindGroup(g_r3d.device, &sbgd);
    WGPUPipelineLayoutDescriptor spld = WGPU_PIPELINE_LAYOUT_DESCRIPTOR_INIT;
    spld.bindGroupLayoutCount = 1u; spld.bindGroupLayouts = &g_r3d.bgl_shadow;
    g_r3d.pl_shadow = wgpuDeviceCreatePipelineLayout(g_r3d.device, &spld);

    // Compile WGSL shader module
    WGPUShaderSourceWGSL wsrc = WGPU_SHADER_SOURCE_WGSL_INIT;
    wsrc.code = (WGPUStringView){FV_WGSL_3D, strlen(FV_WGSL_3D)};
    WGPUShaderModuleDescriptor smd = WGPU_SHADER_MODULE_DESCRIPTOR_INIT;
    smd.nextInChain = &wsrc.chain;
    WGPUShaderModule sm = wgpuDeviceCreateShaderModule(g_r3d.device, &smd);
    if (!sm) { fv_r3d_shutdown(); return 0u; }

    WGPUVertexAttribute attrs[4] = {
        {.format = WGPUVertexFormat_Float32x3, .offset = 0,  .shaderLocation = 0},
        {.format = WGPUVertexFormat_Float32x3, .offset = 12, .shaderLocation = 1},
        {.format = WGPUVertexFormat_Float32x4, .offset = 24, .shaderLocation = 2},
        {.format = WGPUVertexFormat_Float32x2, .offset = 40, .shaderLocation = 3},
    };
    WGPUVertexBufferLayout vbl = WGPU_VERTEX_BUFFER_LAYOUT_INIT;
    vbl.arrayStride = sizeof(FvVert3D);
    vbl.stepMode = WGPUVertexStepMode_Vertex;
    vbl.attributeCount = 4u;
    vbl.attributes = attrs;

    // 1. Shadow depth pipeline (uses pl_shadow with bindings 0..1 only!)
    {
        WGPURenderPipelineDescriptor pd = WGPU_RENDER_PIPELINE_DESCRIPTOR_INIT;
        pd.layout = g_r3d.pl_shadow;
        pd.vertex.module = sm;
        pd.vertex.entryPoint = (WGPUStringView){"vs_shadow", 9};
        pd.vertex.bufferCount = 1u; pd.vertex.buffers = &vbl;
        pd.primitive.topology = WGPUPrimitiveTopology_TriangleList;
        pd.primitive.cullMode = WGPUCullMode_Back;
        WGPUDepthStencilState ds = WGPU_DEPTH_STENCIL_STATE_INIT;
        ds.format = WGPUTextureFormat_Depth32Float;
        ds.depthWriteEnabled = WGPUOptionalBool_True;
        ds.depthCompare = WGPUCompareFunction_Less;
        ds.depthBias = 2; ds.depthBiasSlopeScale = 2.0f;
        pd.depthStencil = &ds;
        g_r3d.pso_shadow = wgpuDeviceCreateRenderPipeline(g_r3d.device, &pd);
    }
    // 2. Skybox pipeline
    {
        WGPURenderPipelineDescriptor pd = WGPU_RENDER_PIPELINE_DESCRIPTOR_INIT;
        pd.layout = g_r3d.pl;
        pd.vertex.module = sm;
        pd.vertex.entryPoint = (WGPUStringView){"vs_sky", 6};
        WGPUColorTargetState ct = WGPU_COLOR_TARGET_STATE_INIT;
        ct.format = WGPUTextureFormat_RGBA8Unorm;
        WGPUFragmentState fs = WGPU_FRAGMENT_STATE_INIT;
        fs.module = sm; fs.entryPoint = (WGPUStringView){"fs_sky", 6};
        fs.targetCount = 1u; fs.targets = &ct;
        pd.fragment = &fs;
        WGPUDepthStencilState ds = WGPU_DEPTH_STENCIL_STATE_INIT;
        ds.format = WGPUTextureFormat_Depth32Float;
        ds.depthWriteEnabled = WGPUOptionalBool_False;
        ds.depthCompare = WGPUCompareFunction_Always;
        pd.depthStencil = &ds;
        g_r3d.pso_sky = wgpuDeviceCreateRenderPipeline(g_r3d.device, &pd);
    }
    // 3. Main Opaque PBR pipeline
    {
        WGPURenderPipelineDescriptor pd = WGPU_RENDER_PIPELINE_DESCRIPTOR_INIT;
        pd.layout = g_r3d.pl;
        pd.vertex.module = sm;
        pd.vertex.entryPoint = (WGPUStringView){"vs_pbr", 6};
        pd.vertex.bufferCount = 1u; pd.vertex.buffers = &vbl;
        pd.primitive.topology = WGPUPrimitiveTopology_TriangleList;
        pd.primitive.cullMode = WGPUCullMode_Back;
        WGPUColorTargetState ct = WGPU_COLOR_TARGET_STATE_INIT;
        ct.format = WGPUTextureFormat_RGBA8Unorm;
        WGPUFragmentState fs = WGPU_FRAGMENT_STATE_INIT;
        fs.module = sm; fs.entryPoint = (WGPUStringView){"fs_pbr", 6};
        fs.targetCount = 1u; fs.targets = &ct;
        pd.fragment = &fs;
        WGPUDepthStencilState ds = WGPU_DEPTH_STENCIL_STATE_INIT;
        ds.format = WGPUTextureFormat_Depth32Float;
        ds.depthWriteEnabled = WGPUOptionalBool_True;
        ds.depthCompare = WGPUCompareFunction_Less;
        pd.depthStencil = &ds;
        g_r3d.pso_pbr = wgpuDeviceCreateRenderPipeline(g_r3d.device, &pd);
    }
    // 4. Additive Glow / Laser / Thruster / Spark VFX pipeline
    {
        WGPURenderPipelineDescriptor pd = WGPU_RENDER_PIPELINE_DESCRIPTOR_INIT;
        pd.layout = g_r3d.pl;
        pd.vertex.module = sm;
        pd.vertex.entryPoint = (WGPUStringView){"vs_vfx", 6};
        pd.vertex.bufferCount = 1u; pd.vertex.buffers = &vbl;
        pd.primitive.topology = WGPUPrimitiveTopology_TriangleList;
        pd.primitive.cullMode = WGPUCullMode_None;
        WGPUBlendState bs = {
            .color = {.operation = WGPUBlendOperation_Add, .srcFactor = WGPUBlendFactor_One, .dstFactor = WGPUBlendFactor_One},
            .alpha = {.operation = WGPUBlendOperation_Add, .srcFactor = WGPUBlendFactor_One, .dstFactor = WGPUBlendFactor_OneMinusSrcAlpha},
        };
        WGPUColorTargetState ct = WGPU_COLOR_TARGET_STATE_INIT;
        ct.format = WGPUTextureFormat_RGBA8Unorm;
        ct.blend = &bs;
        WGPUFragmentState fs = WGPU_FRAGMENT_STATE_INIT;
        fs.module = sm; fs.entryPoint = (WGPUStringView){"fs_vfx", 6};
        fs.targetCount = 1u; fs.targets = &ct;
        pd.fragment = &fs;
        WGPUDepthStencilState ds = WGPU_DEPTH_STENCIL_STATE_INIT;
        ds.format = WGPUTextureFormat_Depth32Float;
        ds.depthWriteEnabled = WGPUOptionalBool_False;
        ds.depthCompare = WGPUCompareFunction_LessEqual;
        pd.depthStencil = &ds;
        g_r3d.pso_vfx = wgpuDeviceCreateRenderPipeline(g_r3d.device, &pd);
    }
    wgpuShaderModuleRelease(sm);

    g_r3d.sun_dir[0] = 0.42f; g_r3d.sun_dir[1] = 0.85f; g_r3d.sun_dir[2] = 0.32f;
    g_r3d.shadow_span = 18.0f;
    g_r3d.ready = (g_r3d.pso_pbr && g_r3d.pso_shadow && g_r3d.pso_sky && g_r3d.pso_vfx);
    return g_r3d.ready ? 1u : 0u;
}

void fv_r3d_shutdown(void) {
    if (g_r3d.pso_shadow) wgpuRenderPipelineRelease(g_r3d.pso_shadow);
    if (g_r3d.pso_sky) wgpuRenderPipelineRelease(g_r3d.pso_sky);
    if (g_r3d.pso_pbr) wgpuRenderPipelineRelease(g_r3d.pso_pbr);
    if (g_r3d.pso_vfx) wgpuRenderPipelineRelease(g_r3d.pso_vfx);
    if (g_r3d.pl) wgpuPipelineLayoutRelease(g_r3d.pl);
    if (g_r3d.pl_shadow) wgpuPipelineLayoutRelease(g_r3d.pl_shadow);
    if (g_r3d.bg) wgpuBindGroupRelease(g_r3d.bg);
    if (g_r3d.bg_shadow) wgpuBindGroupRelease(g_r3d.bg_shadow);
    if (g_r3d.bgl) wgpuBindGroupLayoutRelease(g_r3d.bgl);
    if (g_r3d.bgl_shadow) wgpuBindGroupLayoutRelease(g_r3d.bgl_shadow);
    if (g_r3d.samp_lin) wgpuSamplerRelease(g_r3d.samp_lin);
    if (g_r3d.samp_shadow) wgpuSamplerRelease(g_r3d.samp_shadow);
    if (g_r3d.albedo_view) wgpuTextureViewRelease(g_r3d.albedo_view);
    if (g_r3d.normal_view) wgpuTextureViewRelease(g_r3d.normal_view);
    if (g_r3d.orm_view) wgpuTextureViewRelease(g_r3d.orm_view);
    if (g_r3d.albedo_arr) wgpuTextureRelease(g_r3d.albedo_arr);
    if (g_r3d.normal_arr) wgpuTextureRelease(g_r3d.normal_arr);
    if (g_r3d.orm_arr) wgpuTextureRelease(g_r3d.orm_arr);
    if (g_r3d.color_view) wgpuTextureViewRelease(g_r3d.color_view);
    if (g_r3d.depth_view) wgpuTextureViewRelease(g_r3d.depth_view);
    if (g_r3d.shadow_view) wgpuTextureViewRelease(g_r3d.shadow_view);
    if (g_r3d.color_tex) wgpuTextureRelease(g_r3d.color_tex);
    if (g_r3d.depth_tex) wgpuTextureRelease(g_r3d.depth_tex);
    if (g_r3d.shadow_tex) wgpuTextureRelease(g_r3d.shadow_tex);
    if (g_r3d.vbuf) wgpuBufferRelease(g_r3d.vbuf);
    if (g_r3d.ibuf) wgpuBufferRelease(g_r3d.ibuf);
    if (g_r3d.ubuf) wgpuBufferRelease(g_r3d.ubuf);
    if (g_r3d.inst_buf) wgpuBufferRelease(g_r3d.inst_buf);
    if (g_r3d.readback_buf) wgpuBufferRelease(g_r3d.readback_buf);
    if (g_r3d.queue) wgpuQueueRelease(g_r3d.queue);
    if (g_r3d.device) wgpuDeviceRelease(g_r3d.device);
    if (g_r3d.adapter) wgpuAdapterRelease(g_r3d.adapter);
    if (g_r3d.instance) wgpuInstanceRelease(g_r3d.instance);
    free(g_r3d.bank.verts);
    free(g_r3d.bank.idxs);
    memset(&g_r3d, 0, sizeof(g_r3d));
}

uint32_t fv_r3d_upload_material(uint32_t slot, const uint8_t *albedo, uint64_t alb_len,
                                const uint8_t *nrm, uint64_t nrm_len,
                                const uint8_t *orm, uint64_t orm_len,
                                uint32_t w, uint32_t h) {
    if (!g_r3d.ready || slot >= FV_TEX_SLOTS || w == 0u || h == 0u) return 0u;
    uint64_t need = (uint64_t)w * (uint64_t)h * 4uLL;
    if (albedo && alb_len >= need) upload_tex_layer(g_r3d.albedo_arr, slot, albedo, w, h);
    if (nrm && nrm_len >= need) upload_tex_layer(g_r3d.normal_arr, slot, nrm, w, h);
    if (orm && orm_len >= need) upload_tex_layer(g_r3d.orm_arr, slot, orm, w, h);
    return 1u;
}

void fv_r3d_begin_frame(const float *cam, uint64_t cam_len) {
    // cam[0..2]=eye, cam[3..5]=tgt, cam[6]=fov_deg, cam[7]=time_s, cam[8]=sky_mode,
    // cam[9..11]=sun_dir, cam[12..14]=sun_col, cam[15..17]=amb_col, cam[18]=shadow_span
    if (!g_r3d.ready || !cam || cam_len < 19u) return;
    g_r3d.n_opaque = 0u;
    g_r3d.n_vfx = 0u;
    g_r3d.n_lights = 0u;

    g_r3d.cam_eye[0]=cam[0]; g_r3d.cam_eye[1]=cam[1]; g_r3d.cam_eye[2]=cam[2];
    g_r3d.cam_tgt[0]=cam[3]; g_r3d.cam_tgt[1]=cam[4]; g_r3d.cam_tgt[2]=cam[5];
    float fov = cam[6] > 5.0f ? cam[6] : 42.0f;
    float aspect = (float)g_r3d.width / (float)g_r3d.height;
    float view[16], proj[16];
    mat4_look_at(view, g_r3d.cam_eye, g_r3d.cam_tgt);
    mat4_persp_zo(proj, fov, aspect, 0.25f, 1800.0f);
    mat4_mul(g_r3d.uni.view_proj, proj, view);
    mat4_inv(g_r3d.uni.inv_view_proj, g_r3d.uni.view_proj);

    g_r3d.uni.eye_time[0]=cam[0]; g_r3d.uni.eye_time[1]=cam[1]; g_r3d.uni.eye_time[2]=cam[2]; g_r3d.uni.eye_time[3]=cam[7];
    float sdx=cam[9], sdy=cam[10], sdz=cam[11];
    float sl = sqrtf(sdx*sdx + sdy*sdy + sdz*sdz);
    if (sl < 1e-4f) { sdx=0.35f; sdy=0.88f; sdz=0.30f; sl=1.0f; }
    sdx /= sl; sdy /= sl; sdz /= sl;
    g_r3d.uni.sun_dir_mode[0]=sdx; g_r3d.uni.sun_dir_mode[1]=sdy; g_r3d.uni.sun_dir_mode[2]=sdz; g_r3d.uni.sun_dir_mode[3]=cam[8];
    g_r3d.uni.sun_col_pad[0]=cam[12]; g_r3d.uni.sun_col_pad[1]=cam[13]; g_r3d.uni.sun_col_pad[2]=cam[14]; g_r3d.uni.sun_col_pad[3]=1.0f;
    g_r3d.uni.amb_col_nlights[0]=cam[15]; g_r3d.uni.amb_col_nlights[1]=cam[16]; g_r3d.uni.amb_col_nlights[2]=cam[17]; g_r3d.uni.amb_col_nlights[3]=0.0f;

    float span = cam[18] > 2.0f ? cam[18] : 18.0f;
    float leye[3] = {g_r3d.cam_tgt[0] + sdx * span * 1.4f, g_r3d.cam_tgt[1] + sdy * span * 1.4f, g_r3d.cam_tgt[2] + sdz * span * 1.4f};
    float lv[16], lp[16];
    mat4_look_at(lv, leye, g_r3d.cam_tgt);
    mat4_ortho_zo(lp, span, span, 0.5f, span * 4.0f);
    mat4_mul(g_r3d.uni.light_vp, lp, lv);
}

void fv_r3d_add_light(const float *p, uint64_t len) {
    // p[0..2]=pos, p[3]=radius, p[4..6]=rgb, p[7]=intensity
    if (!g_r3d.ready || !p || len < 8u || g_r3d.n_lights >= FV_MAX_LIGHTS) return;
    FvGpuLight *L = &g_r3d.uni.lights[g_r3d.n_lights++];
    L->pos_rad[0]=p[0]; L->pos_rad[1]=p[1]; L->pos_rad[2]=p[2]; L->pos_rad[3]=p[3];
    L->col_int[0]=p[4]; L->col_int[1]=p[5]; L->col_int[2]=p[6]; L->col_int[3]=p[7];
    g_r3d.uni.amb_col_nlights[3] = (float)g_r3d.n_lights;
}

void fv_r3d_push_inst(uint32_t mesh_id, uint32_t mat_id, uint32_t flags, const float *p, uint64_t len) {
    // p[0..2]=pos, p[3..6]=quat(xyzw), p[7..9]=scale, p[10..13]=tint(rgba),
    // p[14..17]=emissive(rgb,str), p[18..19]=uv_scale(x,y), p[20..23]=rough_mul,metal_mul,rim,tex_emissive
    if (!g_r3d.ready || !p || len < 24u || mesh_id >= FV_MESH_COUNT) return;
    bool is_add = (flags & FV_FLAG_ADDITIVE) != 0u;
    FvPendingInst *slot = NULL;
    if (is_add) {
        if (g_r3d.n_vfx >= FV_MAX_VFX) return;
        slot = &g_r3d.vfx_q[g_r3d.n_vfx++];
    } else {
        if (g_r3d.n_opaque >= FV_MAX_OPAQUE) return;
        slot = &g_r3d.opaque_q[g_r3d.n_opaque++];
    }
    slot->mesh_id = mesh_id;
    mat4_trs_quat(&slot->data, p[0],p[1],p[2], p[3],p[4],p[5],p[6], p[7],p[8],p[9]);
    slot->data.tint[0]=p[10]; slot->data.tint[1]=p[11]; slot->data.tint[2]=p[12]; slot->data.tint[3]=p[13];
    slot->data.emissive[0]=p[14]; slot->data.emissive[1]=p[15]; slot->data.emissive[2]=p[16]; slot->data.emissive[3]=p[17];
    slot->data.uv_mat_flags[0]=p[18]; slot->data.uv_mat_flags[1]=p[19];
    slot->data.uv_mat_flags[2]=(float)(mat_id < FV_TEX_SLOTS ? mat_id : 0u);
    slot->data.uv_mat_flags[3]=(float)flags;
    slot->data.pbr_rim[0]=p[20]; slot->data.pbr_rim[1]=p[21]; slot->data.pbr_rim[2]=p[22]; slot->data.pbr_rim[3]=p[23];
}

void fv_r3d_push_beam(const float *p, uint64_t len) {
    // p[0..2]=a, p[3..5]=b, p[6]=width, p[7..10]=rgba
    if (!g_r3d.ready || !p || len < 11u || g_r3d.n_vfx >= FV_MAX_VFX) return;
    float dx = p[3]-p[0], dy = p[4]-p[1], dz = p[5]-p[2];
    float dist = sqrtf(dx*dx + dy*dy + dz*dz);
    if (dist < 1e-4f) return;
    float mx = (p[0]+p[3])*0.5f, my = (p[1]+p[4])*0.5f, mz = (p[2]+p[5])*0.5f;
    float ux = dx/dist, uy = dy/dist, uz = dz/dist;
    // Build orthonormal basis where +X runs along beam, +Z faces camera-side width
    float cx = g_r3d.cam_eye[0]-mx, cy = g_r3d.cam_eye[1]-my, cz = g_r3d.cam_eye[2]-mz;
    float wx = uy*cz - uz*cy, wy = uz*cx - ux*cz, wz = ux*cy - uy*cx;
    float wl = sqrtf(wx*wx + wy*wy + wz*wz);
    if (wl < 1e-4f) { wx = 0; wy = 0; wz = 1; wl = 1; }
    wx /= wl; wy /= wl; wz /= wl;
    float nx = wy*uz - wz*uy, ny = wz*ux - wx*uz, nz = wx*uy - wy*ux;
    float w = p[6] > 0.005f ? p[6] : 0.06f;
    FvPendingInst *slot = &g_r3d.vfx_q[g_r3d.n_vfx++];
    slot->mesh_id = FV_MESH_PLANE;
    FvGpuInstance *d = &slot->data;
    d->m0[0]=ux*dist; d->m0[1]=uy*dist; d->m0[2]=uz*dist; d->m0[3]=0;
    d->m1[0]=nx;      d->m1[1]=ny;      d->m1[2]=nz;      d->m1[3]=0;
    d->m2[0]=wx*w;    d->m2[1]=wy*w;    d->m2[2]=wz*w;    d->m2[3]=0;
    d->m3[0]=mx;      d->m3[1]=my;      d->m3[2]=mz;      d->m3[3]=1;
    d->tint[0]=p[7]; d->tint[1]=p[8]; d->tint[2]=p[9]; d->tint[3]=p[10];
    d->emissive[0]=p[7]; d->emissive[1]=p[8]; d->emissive[2]=p[9]; d->emissive[3]=1.5f;
    d->uv_mat_flags[0]=1; d->uv_mat_flags[1]=1; d->uv_mat_flags[2]=0; d->uv_mat_flags[3]=(float)(FV_FLAG_ADDITIVE | FV_FLAG_VFX_BEAM);
    d->pbr_rim[0]=1; d->pbr_rim[1]=0; d->pbr_rim[2]=0; d->pbr_rim[3]=0;
}

uint32_t fv_r3d_screen_ray(float nx, float ny, float *out_ray, uint64_t out_len) {
    // nx, ny in [0..1] top-left screen space -> out_ray[0..2]=origin, [3..5]=dir
    if (!g_r3d.ready || !out_ray || out_len < 6u) return 0u;
    float ndc_x = nx * 2.0f - 1.0f;
    float ndc_y = 1.0f - ny * 2.0f;
    const float *M = g_r3d.uni.inv_view_proj;
    float fx = M[0]*ndc_x + M[4]*ndc_y + M[8]*1.0f  + M[12];
    float fy = M[1]*ndc_x + M[5]*ndc_y + M[9]*1.0f  + M[13];
    float fz = M[2]*ndc_x + M[6]*ndc_y + M[10]*1.0f + M[14];
    float fw = M[3]*ndc_x + M[7]*ndc_y + M[11]*1.0f + M[15];
    if (fabsf(fw) < 1e-6f) return 0u;
    float dx = fx/fw - g_r3d.cam_eye[0];
    float dy = fy/fw - g_r3d.cam_eye[1];
    float dz = fz/fw - g_r3d.cam_eye[2];
    float dl = sqrtf(dx*dx + dy*dy + dz*dz);
    if (dl < 1e-5f) return 0u;
    out_ray[0]=g_r3d.cam_eye[0]; out_ray[1]=g_r3d.cam_eye[1]; out_ray[2]=g_r3d.cam_eye[2];
    out_ray[3]=dx/dl; out_ray[4]=dy/dl; out_ray[5]=dz/dl;
    return 1u;
}

uint32_t fv_r3d_render(uint8_t *out_rgba, uint64_t out_len) {
    if (!g_r3d.ready || !out_rgba) return 0u;
    uint64_t tight = (uint64_t)g_r3d.width * (uint64_t)g_r3d.height * 4uLL;
    if (out_len < tight) return 0u;
    uint64_t t0 = now_us();

    // Bucket-sort opaque & VFX instances by mesh_id for minimal GPU draw calls!
    uint32_t op_off[FV_MESH_COUNT], op_cnt[FV_MESH_COUNT];
    uint32_t vx_off[FV_MESH_COUNT], vx_cnt[FV_MESH_COUNT];
    memset(op_cnt, 0, sizeof(op_cnt)); memset(vx_cnt, 0, sizeof(vx_cnt));
    for (uint32_t i = 0; i < g_r3d.n_opaque; i++) op_cnt[g_r3d.opaque_q[i].mesh_id]++;
    for (uint32_t i = 0; i < g_r3d.n_vfx; i++) vx_cnt[g_r3d.vfx_q[i].mesh_id]++;

    uint32_t cur = 0u;
    uint32_t op_w[FV_MESH_COUNT], vx_w[FV_MESH_COUNT];
    for (uint32_t m = 0; m < FV_MESH_COUNT; m++) { op_off[m] = cur; op_w[m] = cur; cur += op_cnt[m]; }
    uint32_t total_op = cur;
    for (uint32_t m = 0; m < FV_MESH_COUNT; m++) { vx_off[m] = cur; vx_w[m] = cur; cur += vx_cnt[m]; }
    uint32_t total_all = cur;

    for (uint32_t i = 0; i < g_r3d.n_opaque; i++) {
        uint32_t m = g_r3d.opaque_q[i].mesh_id;
        g_r3d.sorted_buf[op_w[m]++] = g_r3d.opaque_q[i].data;
    }
    for (uint32_t i = 0; i < g_r3d.n_vfx; i++) {
        uint32_t m = g_r3d.vfx_q[i].mesh_id;
        g_r3d.sorted_buf[vx_w[m]++] = g_r3d.vfx_q[i].data;
    }

    wgpuQueueWriteBuffer(g_r3d.queue, g_r3d.ubuf, 0, &g_r3d.uni, sizeof(FvFrameUniforms));
    if (total_all > 0u) {
        wgpuQueueWriteBuffer(g_r3d.queue, g_r3d.inst_buf, 0, g_r3d.sorted_buf, (size_t)total_all * sizeof(FvGpuInstance));
    }

    WGPUCommandEncoderDescriptor ced = WGPU_COMMAND_ENCODER_DESCRIPTOR_INIT;
    WGPUCommandEncoder enc = wgpuDeviceCreateCommandEncoder(g_r3d.device, &ced);

    // Pass 1: 1024x1024 Directional Shadow Depth Map
    {
        WGPURenderPassDepthStencilAttachment da = WGPU_RENDER_PASS_DEPTH_STENCIL_ATTACHMENT_INIT;
        da.view = g_r3d.shadow_view;
        da.depthLoadOp = WGPULoadOp_Clear;
        da.depthStoreOp = WGPUStoreOp_Store;
        da.depthClearValue = 1.0f;
        WGPURenderPassDescriptor rpd = WGPU_RENDER_PASS_DESCRIPTOR_INIT;
        rpd.depthStencilAttachment = &da;
        WGPURenderPassEncoder rp = wgpuCommandEncoderBeginRenderPass(enc, &rpd);
        wgpuRenderPassEncoderSetPipeline(rp, g_r3d.pso_shadow);
        wgpuRenderPassEncoderSetBindGroup(rp, 0, g_r3d.bg_shadow, 0, NULL);
        wgpuRenderPassEncoderSetVertexBuffer(rp, 0, g_r3d.vbuf, 0, (uint64_t)g_r3d.bank.vlen * sizeof(FvVert3D));
        wgpuRenderPassEncoderSetIndexBuffer(rp, g_r3d.ibuf, WGPUIndexFormat_Uint32, 0, (uint64_t)g_r3d.bank.ilen * sizeof(uint32_t));
        for (uint32_t m = 0; m < FV_MESH_COUNT; m++) {
            if (op_cnt[m] == 0u || m == FV_MESH_PLANE) continue;
            FvMeshRange r = g_r3d.bank.ranges[m];
            wgpuRenderPassEncoderDrawIndexed(rp, r.idx_count, op_cnt[m], r.first_idx, 0, op_off[m]);
        }
        wgpuRenderPassEncoderEnd(rp);
        wgpuRenderPassEncoderRelease(rp);
    }

    // Pass 2: Skybox + Opaque GGX PBR + Additive VFX
    {
        WGPURenderPassColorAttachment ca = WGPU_RENDER_PASS_COLOR_ATTACHMENT_INIT;
        ca.view = g_r3d.color_view;
        ca.loadOp = WGPULoadOp_Clear;
        ca.storeOp = WGPUStoreOp_Store;
        ca.clearValue = (WGPUColor){0.015, 0.025, 0.045, 1.0};
        WGPURenderPassDepthStencilAttachment da = WGPU_RENDER_PASS_DEPTH_STENCIL_ATTACHMENT_INIT;
        da.view = g_r3d.depth_view;
        da.depthLoadOp = WGPULoadOp_Clear;
        da.depthStoreOp = WGPUStoreOp_Store;
        da.depthClearValue = 1.0f;
        WGPURenderPassDescriptor rpd = WGPU_RENDER_PASS_DESCRIPTOR_INIT;
        rpd.colorAttachmentCount = 1u; rpd.colorAttachments = &ca;
        rpd.depthStencilAttachment = &da;
        WGPURenderPassEncoder rp = wgpuCommandEncoderBeginRenderPass(enc, &rpd);
        wgpuRenderPassEncoderSetBindGroup(rp, 0, g_r3d.bg, 0, NULL);

        // 2a. Skybox
        wgpuRenderPassEncoderSetPipeline(rp, g_r3d.pso_sky);
        wgpuRenderPassEncoderDraw(rp, 3u, 1u, 0u, 0u);

        // 2b. Opaque PBR instances
        if (total_op > 0u) {
            wgpuRenderPassEncoderSetPipeline(rp, g_r3d.pso_pbr);
            wgpuRenderPassEncoderSetVertexBuffer(rp, 0, g_r3d.vbuf, 0, (uint64_t)g_r3d.bank.vlen * sizeof(FvVert3D));
            wgpuRenderPassEncoderSetIndexBuffer(rp, g_r3d.ibuf, WGPUIndexFormat_Uint32, 0, (uint64_t)g_r3d.bank.ilen * sizeof(uint32_t));
            for (uint32_t m = 0; m < FV_MESH_COUNT; m++) {
                if (op_cnt[m] == 0u) continue;
                FvMeshRange r = g_r3d.bank.ranges[m];
                wgpuRenderPassEncoderDrawIndexed(rp, r.idx_count, op_cnt[m], r.first_idx, 0, op_off[m]);
            }
        }
        // 2c. Additive VFX instances
        if (g_r3d.n_vfx > 0u) {
            wgpuRenderPassEncoderSetPipeline(rp, g_r3d.pso_vfx);
            wgpuRenderPassEncoderSetVertexBuffer(rp, 0, g_r3d.vbuf, 0, (uint64_t)g_r3d.bank.vlen * sizeof(FvVert3D));
            wgpuRenderPassEncoderSetIndexBuffer(rp, g_r3d.ibuf, WGPUIndexFormat_Uint32, 0, (uint64_t)g_r3d.bank.ilen * sizeof(uint32_t));
            for (uint32_t m = 0; m < FV_MESH_COUNT; m++) {
                if (vx_cnt[m] == 0u) continue;
                FvMeshRange r = g_r3d.bank.ranges[m];
                wgpuRenderPassEncoderDrawIndexed(rp, r.idx_count, vx_cnt[m], r.first_idx, 0, vx_off[m]);
            }
        }
        wgpuRenderPassEncoderEnd(rp);
        wgpuRenderPassEncoderRelease(rp);
    }

    // Copy offscreen color texture -> staging readback buffer
    WGPUTexelCopyTextureInfo src_t = WGPU_TEXEL_COPY_TEXTURE_INFO_INIT;
    src_t.texture = g_r3d.color_tex;
    WGPUTexelCopyBufferInfo dst_b = WGPU_TEXEL_COPY_BUFFER_INFO_INIT;
    dst_b.buffer = g_r3d.readback_buf;
    dst_b.layout.bytesPerRow = g_r3d.bytes_per_row;
    dst_b.layout.rowsPerImage = g_r3d.height;
    WGPUExtent3D ext = {g_r3d.width, g_r3d.height, 1u};
    wgpuCommandEncoderCopyTextureToBuffer(enc, &src_t, &dst_b, &ext);

    WGPUCommandBuffer cb = wgpuCommandEncoderFinish(enc, NULL);
    wgpuCommandEncoderRelease(enc);
    wgpuQueueSubmit(g_r3d.queue, 1u, &cb);
    wgpuCommandBufferRelease(cb);

    FvWgpuWait wm = {0};
    WGPUBufferMapCallbackInfo mcb = WGPU_BUFFER_MAP_CALLBACK_INFO_INIT;
    mcb.mode = WGPUCallbackMode_AllowSpontaneous;
    mcb.callback = cb_map; mcb.userdata1 = &wm;
    uint64_t map_sz = (uint64_t)g_r3d.bytes_per_row * (uint64_t)g_r3d.height;
    wgpuBufferMapAsync(g_r3d.readback_buf, WGPUMapMode_Read, 0u, (size_t)map_sz, mcb);
    while (!atomic_load_explicit(&wm.done, memory_order_acquire)) {
        wgpuDevicePoll(g_r3d.device, true, NULL);
    }
    if (!wm.ok) return 0u;
    const uint8_t *mapped = (const uint8_t *)wgpuBufferGetConstMappedRange(g_r3d.readback_buf, 0u, (size_t)map_sz);
    if (mapped) {
        uint32_t row_tight = g_r3d.width * 4u;
        for (uint32_t y = 0; y < g_r3d.height; y++) {
            memcpy(out_rgba + (size_t)y * row_tight, mapped + (size_t)y * g_r3d.bytes_per_row, row_tight);
        }
    }
    wgpuBufferUnmap(g_r3d.readback_buf);
    g_r3d.last_frame_us = now_us() - t0;
    return 1u;
}

uint64_t fv_r3d_last_frame_us(void) {
    return g_r3d.last_frame_us;
}
