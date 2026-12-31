// Procedural hard-surface 3D mesh library for FREEPORT VECTOR V4 (Pure Blood + wgpu-native).
// Every mesh outputs tight indexed vertices (pos3, nrm3, tan4, uv2 = 48 B) into a single GPU buffer.
#pragma once
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    float px, py, pz;
    float nx, ny, nz;
    float tx, ty, tz, tw;
    float u, v;
} FvVert3D;

typedef struct {
    uint32_t first_idx;
    uint32_t idx_count;
} FvMeshRange;

enum {
    FV_MESH_BOX = 0,
    FV_MESH_CYLINDER = 1,
    FV_MESH_SPHERE = 2,
    FV_MESH_TORUS = 3,
    FV_MESH_KESTREL = 4,
    FV_MESH_CPC_AEGIS = 5,
    FV_MESH_CPC_VANGUARD = 6,
    FV_MESH_STATION = 7,
    FV_MESH_CREW = 8,
    FV_MESH_BOT = 9,
    FV_MESH_TURRET = 10,
    FV_MESH_PLANE = 11,
    FV_MESH_WEDGE = 12,
    FV_MESH_CONE = 13,
    FV_MESH_THIN_RING = 14,
    FV_MESH_COUNT = 15
};

typedef struct {
    FvVert3D *verts;
    uint32_t vlen, vcap;
    uint32_t *idxs;
    uint32_t ilen, icap;
    FvMeshRange ranges[FV_MESH_COUNT];
} FvMeshBank;

static void mb_reserve(FvMeshBank *b, uint32_t add_v, uint32_t add_i) {
    if (b->vlen + add_v > b->vcap) {
        uint32_t nc = b->vcap ? b->vcap * 2u : 4096u;
        while (nc < b->vlen + add_v) nc *= 2u;
        b->verts = (FvVert3D *)realloc(b->verts, (size_t)nc * sizeof(FvVert3D));
        b->vcap = nc;
    }
    if (b->ilen + add_i > b->icap) {
        uint32_t nc = b->icap ? b->icap * 2u : 8192u;
        while (nc < b->ilen + add_i) nc *= 2u;
        b->idxs = (uint32_t *)realloc(b->idxs, (size_t)nc * sizeof(uint32_t));
        b->icap = nc;
    }
}

static uint32_t mb_push_v(FvMeshBank *b, FvVert3D v) {
    mb_reserve(b, 1u, 0u);
    b->verts[b->vlen] = v;
    return b->vlen++;
}

static void mb_push_tri(FvMeshBank *b, uint32_t a, uint32_t c, uint32_t d) {
    mb_reserve(b, 0u, 3u);
    b->idxs[b->ilen++] = a;
    b->idxs[b->ilen++] = c;
    b->idxs[b->ilen++] = d;
}

static void mb_quad(FvMeshBank *b,
    float x0, float y0, float z0, float x1, float y1, float z1,
    float x2, float y2, float z2, float x3, float y3, float z3,
    float nx, float ny, float nz, float tx, float ty, float tz,
    float u0, float v0, float u1, float v1) {
    uint32_t base = b->vlen;
    mb_push_v(b, (FvVert3D){x0,y0,z0, nx,ny,nz, tx,ty,tz,1.0f, u0,v0});
    mb_push_v(b, (FvVert3D){x1,y1,z1, nx,ny,nz, tx,ty,tz,1.0f, u1,v0});
    mb_push_v(b, (FvVert3D){x2,y2,z2, nx,ny,nz, tx,ty,tz,1.0f, u1,v1});
    mb_push_v(b, (FvVert3D){x3,y3,z3, nx,ny,nz, tx,ty,tz,1.0f, u0,v1});
    mb_push_tri(b, base, base+1u, base+2u);
    mb_push_tri(b, base, base+2u, base+3u);
}

static void mb_add_aabb(FvMeshBank *b, float x0, float y0, float z0, float x1, float y1, float z1) {
    float sx = fabsf(x1 - x0), sy = fabsf(y1 - y0), sz = fabsf(z1 - z0);
    float uv_xy_u = fmaxf(sx, 0.25f), uv_xy_v = fmaxf(sy, 0.25f);
    float uv_zy_u = fmaxf(sz, 0.25f), uv_xz_v = fmaxf(sz, 0.25f);
    // +Z front
    mb_quad(b, x0,y0,z1, x1,y0,z1, x1,y1,z1, x0,y1,z1, 0,0,1, 1,0,0, 0,0, uv_xy_u,uv_xy_v);
    // -Z back
    mb_quad(b, x1,y0,z0, x0,y0,z0, x0,y1,z0, x1,y1,z0, 0,0,-1, -1,0,0, 0,0, uv_xy_u,uv_xy_v);
    // +X right
    mb_quad(b, x1,y0,z1, x1,y0,z0, x1,y1,z0, x1,y1,z1, 1,0,0, 0,0,-1, 0,0, uv_zy_u,uv_xy_v);
    // -X left
    mb_quad(b, x0,y0,z0, x0,y0,z1, x0,y1,z1, x0,y1,z0, -1,0,0, 0,0,1, 0,0, uv_zy_u,uv_xy_v);
    // +Y top
    mb_quad(b, x0,y1,z1, x1,y1,z1, x1,y1,z0, x0,y1,z0, 0,1,0, 1,0,0, 0,0, uv_xy_u,uv_xz_v);
    // -Y bottom
    mb_quad(b, x0,y0,z0, x1,y0,z0, x1,y0,z1, x0,y0,z1, 0,-1,0, 1,0,0, 0,0, uv_xy_u,uv_xz_v);
}

static void mb_add_unit_box(FvMeshBank *b) {
    // Unit box [-0.5..+0.5]^3 with 1:1 UVs on every face (crisp crates, walls, doors, panels!)
    mb_quad(b, -0.5f,-0.5f, 0.5f,  0.5f,-0.5f, 0.5f,  0.5f, 0.5f, 0.5f, -0.5f, 0.5f, 0.5f,  0,0,1, 1,0,0, 0,1, 1,0);
    mb_quad(b,  0.5f,-0.5f,-0.5f, -0.5f,-0.5f,-0.5f, -0.5f, 0.5f,-0.5f,  0.5f, 0.5f,-0.5f,  0,0,-1,-1,0,0, 0,1, 1,0);
    mb_quad(b,  0.5f,-0.5f, 0.5f,  0.5f,-0.5f,-0.5f,  0.5f, 0.5f,-0.5f,  0.5f, 0.5f, 0.5f,  1,0,0, 0,0,-1, 0,1, 1,0);
    mb_quad(b, -0.5f,-0.5f,-0.5f, -0.5f,-0.5f, 0.5f, -0.5f, 0.5f, 0.5f, -0.5f, 0.5f,-0.5f, -1,0,0, 0,0,1,  0,1, 1,0);
    mb_quad(b, -0.5f, 0.5f, 0.5f,  0.5f, 0.5f, 0.5f,  0.5f, 0.5f,-0.5f, -0.5f, 0.5f,-0.5f,  0,1,0, 1,0,0,  0,1, 1,0);
    mb_quad(b, -0.5f,-0.5f,-0.5f,  0.5f,-0.5f,-0.5f,  0.5f,-0.5f, 0.5f, -0.5f,-0.5f, 0.5f,  0,-1,0,1,0,0,  0,1, 1,0);
}

static void mb_add_cyl(FvMeshBank *b, float cx, float cy, float cz, float r0, float r1, float h, int segs, int axis) {
    const float pi2 = 6.283185307f;
    float hy = h * 0.5f;
    for (int i = 0; i < segs; i++) {
        float a0 = (float)i * pi2 / (float)segs;
        float a1 = (float)(i + 1) * pi2 / (float)segs;
        float c0 = cosf(a0), s0 = sinf(a0), c1 = cosf(a1), s1 = sinf(a1);
        float u0 = (float)i / (float)segs, u1 = (float)(i + 1) / (float)segs;
        float p[4][3], n[2][3];
        if (axis == 1) { // Y-axis cylinder
            p[0][0]=cx+c0*r0; p[0][1]=cy-hy; p[0][2]=cz+s0*r0;
            p[1][0]=cx+c1*r0; p[1][1]=cy-hy; p[1][2]=cz+s1*r0;
            p[2][0]=cx+c1*r1; p[2][1]=cy+hy; p[2][2]=cz+s1*r1;
            p[3][0]=cx+c0*r1; p[3][1]=cy+hy; p[3][2]=cz+s0*r1;
            n[0][0]=c0; n[0][1]=0; n[0][2]=s0;
            n[1][0]=c1; n[1][1]=0; n[1][2]=s1;
        } else { // Z-axis cylinder
            p[0][0]=cx+c0*r0; p[0][1]=cy+s0*r0; p[0][2]=cz-hy;
            p[1][0]=cx+c1*r0; p[1][1]=cy+s1*r0; p[1][2]=cz-hy;
            p[2][0]=cx+c1*r1; p[2][1]=cy+s1*r1; p[2][2]=cz+hy;
            p[3][0]=cx+c0*r1; p[3][1]=cy+s0*r1; p[3][2]=cz+hy;
            n[0][0]=c0; n[0][1]=s0; n[0][2]=0;
            n[1][0]=c1; n[1][1]=s1; n[1][2]=0;
        }
        uint32_t base = b->vlen;
        mb_push_v(b, (FvVert3D){p[0][0],p[0][1],p[0][2], n[0][0],n[0][1],n[0][2], -s0,0,c0,1, u0,1});
        mb_push_v(b, (FvVert3D){p[1][0],p[1][1],p[1][2], n[1][0],n[1][1],n[1][2], -s1,0,c1,1, u1,1});
        mb_push_v(b, (FvVert3D){p[2][0],p[2][1],p[2][2], n[1][0],n[1][1],n[1][2], -s1,0,c1,1, u1,0});
        mb_push_v(b, (FvVert3D){p[3][0],p[3][1],p[3][2], n[0][0],n[0][1],n[0][2], -s0,0,c0,1, u0,0});
        mb_push_tri(b, base, base+1u, base+2u);
        mb_push_tri(b, base, base+2u, base+3u);
    }
    // Top and bottom caps
    if (axis == 1) {
        if (r1 > 0.001f) {
            uint32_t tc = mb_push_v(b, (FvVert3D){cx,cy+hy,cz, 0,1,0, 1,0,0,1, 0.5f,0.5f});
            for (int i = 0; i < segs; i++) {
                float a0 = (float)i * pi2 / (float)segs, a1 = (float)(i+1) * pi2 / (float)segs;
                uint32_t va = mb_push_v(b, (FvVert3D){cx+cosf(a0)*r1,cy+hy,cz+sinf(a0)*r1, 0,1,0, 1,0,0,1, 0.5f+0.48f*cosf(a0),0.5f+0.48f*sinf(a0)});
                uint32_t vb = mb_push_v(b, (FvVert3D){cx+cosf(a1)*r1,cy+hy,cz+sinf(a1)*r1, 0,1,0, 1,0,0,1, 0.5f+0.48f*cosf(a1),0.5f+0.48f*sinf(a1)});
                mb_push_tri(b, tc, vb, va);
            }
        }
        if (r0 > 0.001f) {
            uint32_t bc = mb_push_v(b, (FvVert3D){cx,cy-hy,cz, 0,-1,0, 1,0,0,1, 0.5f,0.5f});
            for (int i = 0; i < segs; i++) {
                float a0 = (float)i * pi2 / (float)segs, a1 = (float)(i+1) * pi2 / (float)segs;
                uint32_t va = mb_push_v(b, (FvVert3D){cx+cosf(a0)*r0,cy-hy,cz+sinf(a0)*r0, 0,-1,0, 1,0,0,1, 0.5f+0.48f*cosf(a0),0.5f+0.48f*sinf(a0)});
                uint32_t vb = mb_push_v(b, (FvVert3D){cx+cosf(a1)*r0,cy-hy,cz+sinf(a1)*r0, 0,-1,0, 1,0,0,1, 0.5f+0.48f*cosf(a1),0.5f+0.48f*sinf(a1)});
                mb_push_tri(b, bc, va, vb);
            }
        }
    }
}

static void mb_add_sphere(FvMeshBank *b, float cx, float cy, float cz, float rad, int stacks, int slices) {
    const float pi = 3.1415926535f;
    uint32_t base = b->vlen;
    for (int j = 0; j <= stacks; j++) {
        float v = (float)j / (float)stacks;
        float phi = v * pi;
        float sp = sinf(phi), cp = cosf(phi);
        for (int i = 0; i <= slices; i++) {
            float u = (float)i / (float)slices;
            float th = u * 2.0f * pi;
            float ct = cosf(th), st = sinf(th);
            float nx = sp * ct, ny = cp, nz = sp * st;
            mb_push_v(b, (FvVert3D){cx+nx*rad, cy+ny*rad, cz+nz*rad, nx,ny,nz, -st,0,ct,1, u,v});
        }
    }
    uint32_t row = (uint32_t)(slices + 1);
    for (int j = 0; j < stacks; j++) {
        for (int i = 0; i < slices; i++) {
            uint32_t a = base + (uint32_t)j * row + (uint32_t)i;
            uint32_t c = a + row;
            mb_push_tri(b, a, a + 1u, c);
            mb_push_tri(b, a + 1u, c + 1u, c);
        }
    }
}

static void mb_add_torus(FvMeshBank *b, float cx, float cy, float cz, float R, float r, int maj, int min_s, int axis_z) {
    const float pi2 = 6.283185307f;
    uint32_t base = b->vlen;
    for (int i = 0; i <= maj; i++) {
        float u = (float)i / (float)maj;
        float th = u * pi2, ct = cosf(th), st = sinf(th);
        for (int j = 0; j <= min_s; j++) {
            float v = (float)j / (float)min_s;
            float ph = v * pi2, cp = cosf(ph), sp = sinf(ph);
            float rr = R + r * cp;
            float px, py, pz, nx, ny, nz;
            if (axis_z) {
                px = cx + rr * ct; py = cy + rr * st; pz = cz + r * sp;
                nx = cp * ct;      ny = cp * st;      nz = sp;
            } else {
                px = cx + rr * ct; py = cy + r * sp;  pz = cz + rr * st;
                nx = cp * ct;      ny = sp;           nz = cp * st;
            }
            mb_push_v(b, (FvVert3D){px,py,pz, nx,ny,nz, -st,0,ct,1, u*4.0f,v});
        }
    }
    uint32_t row = (uint32_t)(min_s + 1);
    for (int i = 0; i < maj; i++) {
        for (int j = 0; j < min_s; j++) {
            uint32_t a = base + (uint32_t)i * row + (uint32_t)j;
            uint32_t c = a + row;
            mb_push_tri(b, a, a + 1u, c);
            mb_push_tri(b, a + 1u, c + 1u, c);
        }
    }
}

static void mb_build_all(FvMeshBank *b) {
    memset(b, 0, sizeof(*b));
    // 0: Unit box [-0.5..+0.5]
    uint32_t s = b->ilen; mb_add_unit_box(b); b->ranges[FV_MESH_BOX] = (FvMeshRange){s, b->ilen - s};
    // 1: Unit Y-cylinder (r=0.5, h=1.0)
    s = b->ilen; mb_add_cyl(b, 0,0,0, 0.5f,0.5f, 1.0f, 20, 1); b->ranges[FV_MESH_CYLINDER] = (FvMeshRange){s, b->ilen - s};
    // 2: Unit sphere (r=0.5)
    s = b->ilen; mb_add_sphere(b, 0,0,0, 0.5f, 18, 28); b->ranges[FV_MESH_SPHERE] = (FvMeshRange){s, b->ilen - s};
    // 3: Unit torus in XZ plane (R=0.5, r=0.065)
    s = b->ilen; mb_add_torus(b, 0,0,0, 0.5f, 0.065f, 32, 10, 0); b->ranges[FV_MESH_TORUS] = (FvMeshRange){s, b->ilen - s};

    // 4: Sculpted MV Kestrel-7 Hero Freighter (nose +Z, normalized ~2.0 long)
    s = b->ilen;
    mb_add_aabb(b, -0.46f,-0.22f,-0.78f,  0.46f, 0.24f, 0.42f); // Main cargo fuselage
    mb_add_aabb(b, -0.26f,-0.16f, 0.40f,  0.26f, 0.20f, 0.86f); // Forward cockpit nose
    mb_add_aabb(b, -0.15f,-0.12f, 0.84f,  0.15f, 0.10f, 1.08f); // Nose sensor prow
    mb_add_aabb(b, -0.20f, 0.18f, 0.26f,  0.20f, 0.34f, 0.72f); // Dorsal cockpit canopy ridge
    mb_add_aabb(b, -0.92f,-0.08f,-0.62f, -0.44f, 0.08f, 0.14f); // Port swept stub wing
    mb_add_aabb(b,  0.44f,-0.08f,-0.62f,  0.92f, 0.08f, 0.14f); // Starboard swept stub wing
    mb_add_aabb(b, -0.58f,-0.16f,-0.98f, -0.22f, 0.18f,-0.54f); // Port main drive nacelle
    mb_add_aabb(b,  0.22f,-0.16f,-0.98f,  0.58f, 0.18f,-0.54f); // Starboard main drive nacelle
    mb_add_aabb(b, -0.46f, 0.22f,-0.76f, -0.34f, 0.48f,-0.46f); // Port canted tail fin
    mb_add_aabb(b,  0.34f, 0.22f,-0.76f,  0.46f, 0.48f,-0.46f); // Starboard canted tail fin
    mb_add_cyl(b, -0.40f, 0.01f,-1.04f, 0.14f,0.12f, 0.18f, 12, 2); // Port thruster bell
    mb_add_cyl(b,  0.40f, 0.01f,-1.04f, 0.14f,0.12f, 0.18f, 12, 2); // Starboard thruster bell
    b->ranges[FV_MESH_KESTREL] = (FvMeshRange){s, b->ilen - s};

    // 5: CPC-Aegis Heavy Twin-Boom Catamaran Carrier (faithful to intro/fleet.blood, nose +Z)
    s = b->ilen;
    mb_add_aabb(b, -0.50f,-0.15f,-0.95f, -0.22f, 0.15f, 0.92f); // Port armored rail-pincer boom
    mb_add_aabb(b,  0.22f,-0.15f,-0.95f,  0.50f, 0.15f, 0.92f); // Starboard rail-pincer boom
    mb_add_aabb(b, -0.46f,-0.11f, 0.90f, -0.26f, 0.11f, 1.24f); // Port forward sensor mandible
    mb_add_aabb(b,  0.26f,-0.11f, 0.90f,  0.46f, 0.11f, 1.24f); // Starboard forward mandible
    mb_add_aabb(b, -0.64f,-0.10f,-0.48f, -0.50f, 0.10f, 0.36f); // Port Mag-Clamp enforcement pods
    mb_add_aabb(b,  0.50f,-0.10f,-0.48f,  0.64f, 0.10f, 0.36f); // Starboard Mag-Clamp pods
    mb_add_aabb(b, -0.52f,-0.20f,-1.04f,  0.52f, 0.22f,-0.46f); // Stern heavy engineering bridge
    mb_add_aabb(b, -0.24f, 0.16f,-0.26f,  0.24f, 0.26f,-0.04f); // Midship dorsal cross-truss
    mb_add_aabb(b,  0.24f, 0.15f,-0.74f,  0.52f, 0.56f,-0.24f); // Asymmetric starboard command pylon
    mb_add_aabb(b,  0.16f, 0.44f,-0.52f,  0.58f, 0.62f,-0.06f); // Cantilevered command deck
    mb_add_torus(b, 0.0f, 0.02f, 0.28f, 0.24f, 0.055f, 20, 8, 1); // Central Customs Interdictor Ring!
    b->ranges[FV_MESH_CPC_AEGIS] = (FvMeshRange){s, b->ilen - s};

    // 6: CPC-Vanguard Patrol Interceptor Corvette (vertical blade + annular shroud ring!)
    s = b->ilen;
    mb_add_aabb(b, -0.14f,-0.32f,-0.82f,  0.14f, 0.34f, 0.72f); // Vertical-blade core hull
    mb_add_aabb(b, -0.09f,-0.14f, 0.70f,  0.09f, 0.14f, 1.05f); // Forward enforcement cannon prow
    mb_add_torus(b, 0.0f, 0.0f, -0.18f, 0.46f, 0.07f, 24, 8, 1); // Annular Ion-Shroud Ring!
    mb_add_aabb(b, -0.44f,-0.05f,-0.26f,  0.44f, 0.05f,-0.10f); // Horizontal ring struts
    b->ranges[FV_MESH_CPC_VANGUARD] = (FvMeshRange){s, b->ilen - s};

    // 7: Kestrel Orbital Station (central hub + twin rotating habitat rings + hangar dock!)
    s = b->ilen;
    mb_add_cyl(b, 0,0,0, 0.28f,0.24f, 1.50f, 16, 1);            // Central command spire
    mb_add_torus(b, 0, 0.26f,0, 0.88f, 0.11f, 32, 10, 0);       // Upper habitat ring
    mb_add_torus(b, 0,-0.26f,0, 0.76f, 0.09f, 32, 10, 0);       // Lower industrial ring
    mb_add_aabb(b, -0.88f, 0.20f,-0.07f,  0.88f, 0.32f, 0.07f); // Ring radial truss X
    mb_add_aabb(b, -0.07f, 0.20f,-0.88f,  0.07f, 0.32f, 0.88f); // Ring radial truss Z
    mb_add_aabb(b, -0.76f,-0.32f,-0.06f,  0.76f,-0.20f, 0.06f); // Lower truss X
    mb_add_aabb(b, -0.06f,-0.32f,-0.76f,  0.06f,-0.20f, 0.76f); // Lower truss Z
    mb_add_aabb(b, -0.34f,-0.18f, 0.24f,  0.34f, 0.18f, 0.62f); // Hangar Bay 7 Docking Mouth!
    b->ranges[FV_MESH_STATION] = (FvMeshRange){s, b->ilen - s};

    // 8: Articulated 3D Spacer Crew / Pirate / Inspector (height ~1.0, feet at y=0)
    s = b->ilen;
    mb_add_aabb(b, -0.14f, 0.00f,-0.08f, -0.03f, 0.34f, 0.08f); // Left boot/leg
    mb_add_aabb(b,  0.03f, 0.00f,-0.08f,  0.14f, 0.34f, 0.08f); // Right boot/leg
    mb_add_aabb(b, -0.20f, 0.33f,-0.13f,  0.20f, 0.74f, 0.13f); // Armored flight jacket torso
    mb_add_aabb(b, -0.16f, 0.40f,-0.22f,  0.16f, 0.70f,-0.12f); // EVA life-support backpack
    mb_add_aabb(b, -0.31f, 0.38f,-0.08f, -0.19f, 0.71f, 0.10f); // Left arm
    mb_add_aabb(b,  0.19f, 0.38f,-0.08f,  0.31f, 0.71f, 0.20f); // Right arm holding tool/rifle
    mb_add_sphere(b, 0.0f, 0.88f, 0.02f, 0.15f, 10, 14);        // Helmet / head
    b->ranges[FV_MESH_CREW] = (FvMeshRange){s, b->ilen - s};

    // 9: Compact 3D Industrial Utility Bot (Tinkerer / Repair-Bot / Defense-Bot, feet at y=0)
    s = b->ilen;
    mb_add_aabb(b, -0.24f, 0.00f,-0.22f, -0.12f, 0.18f, 0.22f); // Left tread pod
    mb_add_aabb(b,  0.12f, 0.00f,-0.22f,  0.24f, 0.18f, 0.22f); // Right tread pod
    mb_add_aabb(b, -0.20f, 0.16f,-0.18f,  0.20f, 0.54f, 0.18f); // Utility boxy chassis
    mb_add_cyl(b, 0.0f, 0.64f, 0.02f, 0.16f, 0.14f, 0.18f, 12, 1); // Rotating sensor dome
    mb_add_aabb(b, -0.29f, 0.30f, 0.00f, -0.19f, 0.42f, 0.26f); // Left manipulator arm
    mb_add_aabb(b,  0.19f, 0.30f, 0.00f,  0.29f, 0.42f, 0.30f); // Right welder/blaster arm
    b->ranges[FV_MESH_BOT] = (FvMeshRange){s, b->ilen - s};

    // 10: Compact Automated Sentry Turret Pod (base at y=0)
    s = b->ilen;
    mb_add_cyl(b, 0, 0.10f, 0, 0.42f, 0.36f, 0.20f, 10, 1);     // Armored octagonal pedestal
    mb_add_aabb(b, -0.24f, 0.20f,-0.26f,  0.24f, 0.56f, 0.24f); // Gunmetal turret housing
    mb_add_cyl(b, -0.11f, 0.38f, 0.38f, 0.055f,0.045f, 0.42f, 10, 2); // Twin cannon L
    mb_add_cyl(b,  0.11f, 0.38f, 0.38f, 0.055f,0.045f, 0.42f, 10, 2); // Twin cannon R
    b->ranges[FV_MESH_TURRET] = (FvMeshRange){s, b->ilen - s};

    // 11: Unit XZ Plane (y=0, [-0.5..+0.5])
    s = b->ilen;
    mb_quad(b, -0.5f,0, 0.5f,  0.5f,0, 0.5f,  0.5f,0,-0.5f, -0.5f,0,-0.5f, 0,1,0, 1,0,0, 0,1, 1,0);
    b->ranges[FV_MESH_PLANE] = (FvMeshRange){s, b->ilen - s};

    // 12: Sloped Armor Wedge (beveled bulkhead / ship nose)
    s = b->ilen;
    mb_quad(b, -0.5f,-0.5f, 0.5f,  0.5f,-0.5f, 0.5f,  0.5f, 0.5f,-0.5f, -0.5f, 0.5f,-0.5f, 0,0.707f,0.707f, 1,0,0, 0,1, 1,0);
    mb_quad(b,  0.5f,-0.5f,-0.5f, -0.5f,-0.5f,-0.5f, -0.5f, 0.5f,-0.5f,  0.5f, 0.5f,-0.5f, 0,0,-1,-1,0,0, 0,1, 1,0);
    mb_quad(b, -0.5f,-0.5f,-0.5f,  0.5f,-0.5f,-0.5f,  0.5f,-0.5f, 0.5f, -0.5f,-0.5f, 0.5f, 0,-1,0, 1,0,0, 0,1, 1,0);
    {
        uint32_t a=mb_push_v(b,(FvVert3D){0.5f,-0.5f,0.5f, 1,0,0, 0,0,-1,1, 0,1});
        uint32_t c=mb_push_v(b,(FvVert3D){0.5f,-0.5f,-0.5f,1,0,0, 0,0,-1,1, 1,1});
        uint32_t d=mb_push_v(b,(FvVert3D){0.5f,0.5f,-0.5f, 1,0,0, 0,0,-1,1, 1,0});
        mb_push_tri(b,a,c,d);
        uint32_t e=mb_push_v(b,(FvVert3D){-0.5f,-0.5f,-0.5f,-1,0,0,0,0,1,1, 0,1});
        uint32_t f=mb_push_v(b,(FvVert3D){-0.5f,-0.5f,0.5f, -1,0,0,0,0,1,1, 1,1});
        uint32_t g=mb_push_v(b,(FvVert3D){-0.5f,0.5f,-0.5f, -1,0,0,0,0,1,1, 0,0});
        mb_push_tri(b,e,f,g);
    }
    b->ranges[FV_MESH_WEDGE] = (FvMeshRange){s, b->ilen - s};

    // 13: Exhaust Plume / Scanner Cone (tip at +Y=+0.5, base at -Y=-0.5)
    s = b->ilen; mb_add_cyl(b, 0,0,0, 0.5f, 0.02f, 1.0f, 18, 1); b->ranges[FV_MESH_CONE] = (FvMeshRange){s, b->ilen - s};

    // 14: Razor-Thin Holographic Orbital / Radar / Galaxy Ring (R=0.5, r=0.007, 64 segments!)
    s = b->ilen; mb_add_torus(b, 0,0,0, 0.5f, 0.007f, 64, 6, 0); b->ranges[FV_MESH_THIN_RING] = (FvMeshRange){s, b->ilen - s};
}
