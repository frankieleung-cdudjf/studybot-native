package com.tifen.chem.gl3d

/**
 * GLSL ES 3.00 着色器集：
 * - PBR：GGX 法线分布 + Smith 几何项 + Schlick 菲涅尔，albedo/normal/roughness/metalness 贴图
 * - 光照：方向光（带 PCF 阴影贴图）+ 点光（火焰）+ 环境 IBL（environment_lab.png 等距柱状采样，
 *   粗糙度驱动 mip 层级近似预过滤）
 * - 输出：ACES filmic tonemapping + sRGB 编码；玻璃菲涅尔 alpha；液体 wrap-diffuse 次表面近似
 */
object GlShaders {

    const val PBR_VERT = """#version 300 es
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec3 aNormal;
layout(location = 2) in vec2 aUv;
layout(location = 3) in vec4 aTangent;
uniform mat4 uModel;
uniform mat4 uView;
uniform mat4 uProj;
uniform mat4 uLightSpace;
uniform mat3 uNormalMat;
uniform float uUvScale;
out vec3 vWorldPos;
out vec3 vNormal;
out vec2 vUv;
out vec3 vTangent;
out float vTangentW;
out vec4 vLightPos;
void main() {
    vec4 world = uModel * vec4(aPos, 1.0);
    vWorldPos = world.xyz;
    vNormal = normalize(uNormalMat * aNormal);
    vTangent = normalize(uNormalMat * aTangent.xyz);
    vTangentW = aTangent.w;
    vUv = aUv * uUvScale;
    vLightPos = uLightSpace * world;
    gl_Position = uProj * uView * world;
}
"""

    const val PBR_FRAG = """#version 300 es
precision highp float;
in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
in vec3 vTangent;
in float vTangentW;
in vec4 vLightPos;
out vec4 fragColor;

uniform sampler2D uAlbedoMap;
uniform sampler2D uNormalMap;
uniform sampler2D uRoughMap;
uniform sampler2D uMetalMap;
uniform sampler2D uEnvMap;
uniform sampler2D uShadowMap;

uniform vec3 uAlbedo;
uniform float uAlpha;
uniform float uRoughness;
uniform float uMetalness;
uniform vec3 uEmissive;
uniform float uEmissiveIntensity;
uniform float uGlass;
uniform float uLiquid;
uniform float uHighlight;
uniform float uReceiveShadow;
uniform float uTime;

uniform vec3 uCamPos;
uniform vec3 uDirLightDir;
uniform vec3 uDirLightColor;
uniform vec3 uPointLightPos;
uniform vec3 uPointLightColor;
uniform float uPointLightIntensity;
uniform float uEnvIntensity;
uniform float uExposure;

const float PI = 3.14159265359;

vec3 envSample(vec3 dir, float lod) {
    vec2 uv = vec2(atan(dir.z, dir.x) / (2.0 * PI) + 0.5,
                   acos(clamp(dir.y, -1.0, 1.0)) / PI);
    return textureLod(uEnvMap, uv, lod).rgb;
}

float distributionGGX(vec3 N, vec3 H, float roughness) {
    float a = roughness * roughness;
    float a2 = a * a;
    float nDotH = max(dot(N, H), 0.0);
    float denom = nDotH * nDotH * (a2 - 1.0) + 1.0;
    return a2 / (PI * denom * denom);
}

float geometrySchlickGGX(float nDotV, float roughness) {
    float r = roughness + 1.0;
    float k = (r * r) / 8.0;
    return nDotV / (nDotV * (1.0 - k) + k);
}

float geometrySmith(vec3 N, vec3 V, vec3 L, float roughness) {
    float nDotV = max(dot(N, V), 0.0);
    float nDotL = max(dot(N, L), 0.0);
    return geometrySchlickGGX(nDotV, roughness) * geometrySchlickGGX(nDotL, roughness);
}

vec3 fresnelSchlick(float cosTheta, vec3 F0) {
    return F0 + (1.0 - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

vec3 fresnelSchlickRoughness(float cosTheta, vec3 F0, float roughness) {
    return F0 + (max(vec3(1.0 - roughness), F0) - F0) *
        pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

float shadowFactor(vec3 N, vec3 L) {
    if (uReceiveShadow < 0.5) return 1.0;
    vec3 proj = vLightPos.xyz / vLightPos.w;
    proj = proj * 0.5 + 0.5;
    if (proj.z > 1.0 || proj.x < 0.0 || proj.x > 1.0 || proj.y < 0.0 || proj.y > 1.0) return 1.0;
    float bias = max(0.0016 * (1.0 - dot(N, L)), 0.00035);
    float shadow = 0.0;
    vec2 texel = 1.0 / vec2(textureSize(uShadowMap, 0));
    for (int x = -1; x <= 1; x++) {
        for (int y = -1; y <= 1; y++) {
            float closest = texture(uShadowMap, proj.xy + vec2(float(x), float(y)) * texel).r;
            shadow += (proj.z - bias > closest) ? 1.0 : 0.0;
        }
    }
    return 1.0 - (shadow / 9.0) * 0.82;
}

vec3 aces(vec3 x) {
    return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

vec3 toSrgb(vec3 c) {
    return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055,
               step(vec3(0.0031308), c));
}

void main() {
    vec4 albedoTex = texture(uAlbedoMap, vUv);
    vec3 albedo = uAlbedo * albedoTex.rgb;
    float alpha = uAlpha * albedoTex.a;
    float roughness = clamp(uRoughness * texture(uRoughMap, vUv).r, 0.035, 1.0);
    float metalness = clamp(uMetalness * texture(uMetalMap, vUv).r, 0.0, 1.0);

    vec3 N = normalize(vNormal);
    vec3 T = normalize(vTangent - N * dot(N, vTangent));
    vec3 B = cross(N, T) * vTangentW;
    vec3 nTex = texture(uNormalMap, vUv).rgb * 2.0 - 1.0;
    if (length(nTex.xy) > 0.001) {
        N = normalize(mat3(T, B, N) * nTex);
    }
    if (!gl_FrontFacing) N = -N;

    vec3 V = normalize(uCamPos - vWorldPos);
    vec3 F0 = mix(vec3(0.04), albedo, metalness);
    if (uGlass > 0.5) F0 = vec3(0.055);

    vec3 Lo = vec3(0.0);

    // 方向光
    {
        vec3 L = normalize(-uDirLightDir);
        vec3 H = normalize(V + L);
        float nDotL = max(dot(N, L), 0.0);
        float wrap = uLiquid > 0.5 ? clamp((dot(N, L) + 0.55) / 1.55, 0.0, 1.0) : nDotL;
        float D = distributionGGX(N, H, roughness);
        float G = geometrySmith(N, V, L, roughness);
        vec3 F = fresnelSchlick(max(dot(H, V), 0.0), F0);
        vec3 spec = (D * G * F) / max(4.0 * max(dot(N, V), 0.0) * nDotL, 0.001);
        vec3 kD = (vec3(1.0) - F) * (1.0 - metalness);
        float shadow = shadowFactor(N, L);
        Lo += (kD * albedo / PI * wrap + spec * nDotL) * uDirLightColor * shadow;
    }

    // 点光（火焰/灯光）
    if (uPointLightIntensity > 0.001) {
        vec3 toLight = uPointLightPos - vWorldPos;
        float dist = length(toLight);
        vec3 L = toLight / max(dist, 0.001);
        vec3 H = normalize(V + L);
        float atten = uPointLightIntensity / (1.0 + 1.6 * dist * dist);
        float nDotL = max(dot(N, L), 0.0);
        float D = distributionGGX(N, H, roughness);
        float G = geometrySmith(N, V, L, roughness);
        vec3 F = fresnelSchlick(max(dot(H, V), 0.0), F0);
        vec3 spec = (D * G * F) / max(4.0 * max(dot(N, V), 0.0) * nDotL, 0.001);
        vec3 kD = (vec3(1.0) - F) * (1.0 - metalness);
        Lo += (kD * albedo / PI + spec) * uPointLightColor * atten * nDotL;
    }

    // 环境 IBL（等距柱状近似预过滤）
    {
        vec3 F = fresnelSchlickRoughness(max(dot(N, V), 0.0), F0, roughness);
        vec3 kD = (vec3(1.0) - F) * (1.0 - metalness);
        vec3 irradiance = envSample(N, 6.0);
        vec3 diffuse = irradiance * albedo;
        vec3 R = reflect(-V, N);
        vec3 prefiltered = envSample(R, roughness * 5.0);
        vec3 specular = prefiltered * F;
        float ao = 0.92;
        Lo += (kD * diffuse + specular) * uEnvIntensity * ao;
    }

    vec3 color = Lo + uEmissive * uEmissiveIntensity;

    // 步骤高亮恒定辉光（不脉冲、不闪烁）
    if (uHighlight > 0.001) {
        color += vec3(1.0, 0.62, 0.12) * uHighlight * 0.22;
    }

    // 玻璃：菲涅尔决定不透明度，边缘与掠射角更实
    if (uGlass > 0.5) {
        float fres = pow(1.0 - max(dot(N, V), 0.0), 3.0);
        alpha = clamp(alpha + fres * 0.62, 0.0, 0.94);
    }

    color = aces(color * uExposure);
    fragColor = vec4(toSrgb(color), alpha);
}
"""

    const val DEPTH_VERT = """#version 300 es
layout(location = 0) in vec3 aPos;
uniform mat4 uModel;
uniform mat4 uLightVP;
void main() { gl_Position = uLightVP * uModel * vec4(aPos, 1.0); }
"""

    const val DEPTH_FRAG = """#version 300 es
precision mediump float;
void main() { }
"""

    const val BG_VERT = """#version 300 es
out vec2 vNdc;
void main() {
    vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
    vNdc = p * 2.0 - 1.0;
    gl_Position = vec4(vNdc, 0.99999, 1.0);
}
"""

    const val BG_FRAG = """#version 300 es
precision highp float;
in vec2 vNdc;
out vec4 fragColor;
uniform sampler2D uEnvMap;
uniform vec3 uCamRight;
uniform vec3 uCamUp;
uniform vec3 uCamForward;
uniform float uTanHalfFov;
uniform float uAspect;
uniform float uDim;
uniform float uExposure;
const float PI = 3.14159265359;
vec3 aces(vec3 x) {
    return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}
vec3 toSrgb(vec3 c) {
    return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055,
               step(vec3(0.0031308), c));
}
void main() {
    vec3 dir = normalize(uCamForward
        + uCamRight * (vNdc.x * uTanHalfFov * uAspect)
        + uCamUp * (vNdc.y * uTanHalfFov));
    vec2 uv = vec2(atan(dir.z, dir.x) / (2.0 * PI) + 0.5,
                   acos(clamp(dir.y, -1.0, 1.0)) / PI);
    vec3 env = textureLod(uEnvMap, uv, 3.2).rgb;
    // 实验室深青色调 + 底部压暗，与 App 深色主题统一
    vec3 graded = env * vec3(0.72, 0.95, 1.0) * uDim;
    float horizon = smoothstep(-0.55, 0.25, dir.y);
    graded *= mix(0.45, 1.0, horizon);
    float vignette = 1.0 - 0.38 * dot(vNdc, vNdc) * 0.5;
    vec3 color = aces(graded * uExposure) * vignette;
    fragColor = vec4(toSrgb(color), 1.0);
}
"""

    const val PARTICLE_VERT = """#version 300 es
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec4 aColor;
layout(location = 2) in float aSize;
layout(location = 3) in float aKind;
uniform mat4 uViewProj;
uniform float uPixelScale;
out vec4 vColor;
out float vKind;
void main() {
    vec4 clip = uViewProj * vec4(aPos, 1.0);
    gl_Position = clip;
    float dist = max(clip.w, 0.05);
    gl_PointSize = clamp(aSize * uPixelScale / dist, 1.0, 300.0);
    vColor = aColor;
    vKind = aKind;
}
"""

    const val PARTICLE_FRAG = """#version 300 es
precision highp float;
in vec4 vColor;
in float vKind;
out vec4 fragColor;
vec3 toSrgb(vec3 c) {
    return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055,
               step(vec3(0.0031308), c));
}
void main() {
    vec2 pc = gl_PointCoord * 2.0 - 1.0;
    float r2 = dot(pc, pc);
    if (r2 > 1.0) discard;
    float r = sqrt(r2);
    float alpha = vColor.a;
    vec3 rgb = vColor.rgb;
    if (vKind < 0.5) {
        // 柔和圆点（沉淀/离子/尘埃）
        alpha *= 1.0 - smoothstep(0.25, 1.0, r);
    } else if (vKind < 1.5) {
        // 气泡：透明内腔 + 亮环 + 高光点
        float ring = smoothstep(0.55, 0.92, r) * (1.0 - smoothstep(0.94, 1.0, r));
        float spec = 1.0 - smoothstep(0.0, 0.35, length(pc - vec2(-0.38, -0.38)));
        alpha *= 0.16 + ring * 0.85 + spec * 0.9;
        rgb += vec3(spec * 0.8);
    } else if (vKind < 2.5) {
        // 火花/火焰：热核
        float core = 1.0 - smoothstep(0.0, 1.0, r);
        alpha *= core * core;
        rgb += vec3(1.0, 0.75, 0.35) * pow(core, 3.0) * 1.6;
    } else {
        // 烟雾/蒸汽：极柔
        alpha *= (1.0 - smoothstep(0.0, 1.0, r)) * 0.55;
    }
    fragColor = vec4(toSrgb(rgb), alpha);
}
"""

    const val LABEL_VERT = """#version 300 es
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec2 aUv;
uniform mat4 uViewProj;
out vec2 vUv;
void main() {
    vUv = aUv;
    gl_Position = uViewProj * vec4(aPos, 1.0);
}
"""

    const val LABEL_FRAG = """#version 300 es
precision highp float;
in vec2 vUv;
out vec4 fragColor;
uniform sampler2D uTex;
uniform float uAlpha;
void main() {
    vec4 c = texture(uTex, vUv);
    fragColor = vec4(c.rgb, c.a * uAlpha);
}
"""

    const val LINE_VERT = """#version 300 es
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec4 aColor;
uniform mat4 uViewProj;
out vec4 vColor;
void main() {
    vColor = aColor;
    gl_Position = uViewProj * vec4(aPos, 1.0);
}
"""

    const val LINE_FRAG = """#version 300 es
precision highp float;
in vec4 vColor;
out vec4 fragColor;
void main() { fragColor = vColor; }
"""

    // ---- 降级路径（2026-12-16 线 A）----
    // vivo X100（天玑 9300 / Mali-G720）上完整 PBR 程序若因驱动编译/链接
    // 失败，旧版整页锁死「暂时不可用」且省电重试原样重编同一程序必然再挂。
    // 现引擎自动逐级换程序：SIMPLE（mediump、单张 albedo、Lambert+高光，
    // 无阴影/无环境采样/无法线贴图）-> MINIMAL（零纹理、纯色 Lambert）。
    // 两级都不用 textureLod/textureSize/多采样器，避开 Mali 上最易出问题的
    // 构造；顶点属性 location 与完整路径一致，同一 VAO 可直接复用。
    const val SIMPLE_VERT = """#version 300 es
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec3 aNormal;
layout(location = 2) in vec2 aUv;
uniform mat4 uModel;
uniform mat4 uView;
uniform mat4 uProj;
uniform mat3 uNormalMat;
uniform float uUvScale;
out vec3 vWorldPos;
out vec3 vNormal;
out vec2 vUv;
void main() {
    vec4 world = uModel * vec4(aPos, 1.0);
    vWorldPos = world.xyz;
    vNormal = normalize(uNormalMat * aNormal);
    vUv = aUv * uUvScale;
    gl_Position = uProj * uView * world;
}
"""

    const val SIMPLE_FRAG = """#version 300 es
precision mediump float;
in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
out vec4 fragColor;
uniform sampler2D uAlbedoMap;
uniform vec3 uAlbedo;
uniform float uAlpha;
uniform float uRoughness;
uniform vec3 uEmissive;
uniform float uEmissiveIntensity;
uniform float uGlass;
uniform float uHighlight;
uniform vec3 uCamPos;
uniform vec3 uDirLightDir;
uniform vec3 uDirLightColor;
uniform float uExposure;
vec3 toSrgb(vec3 c) {
    vec3 x = clamp(c, 0.0, 1.0);
    return mix(x * 12.92, 1.055 * pow(x, vec3(0.4167)) - 0.055,
               step(vec3(0.0031308), x));
}
void main() {
    vec4 tex = texture(uAlbedoMap, vUv);
    vec3 albedo = uAlbedo * tex.rgb;
    float alpha = uAlpha * tex.a;
    vec3 N = normalize(vNormal);
    if (!gl_FrontFacing) N = -N;
    vec3 V = normalize(uCamPos - vWorldPos);
    vec3 L = normalize(-uDirLightDir);
    float nDotL = max(dot(N, L), 0.0);
    vec3 H = normalize(V + L);
    float shininess = mix(96.0, 8.0, clamp(uRoughness, 0.0, 1.0));
    float spec = pow(max(dot(N, H), 0.0), shininess) * 0.35;
    vec3 color = albedo * (0.32 + 0.85 * nDotL) + spec * nDotL;
    color += uEmissive * uEmissiveIntensity;
    if (uHighlight > 0.001) color += vec3(1.0, 0.62, 0.12) * uHighlight * 0.22;
    if (uGlass > 0.5) {
        float fres = pow(1.0 - max(dot(N, V), 0.0), 3.0);
        alpha = clamp(alpha + fres * 0.62, 0.0, 0.94);
    }
    fragColor = vec4(toSrgb(color * uExposure * 0.72), alpha);
}
"""

    const val MINIMAL_FRAG = """#version 300 es
precision mediump float;
in vec3 vWorldPos;
in vec3 vNormal;
in vec2 vUv;
out vec4 fragColor;
uniform vec3 uAlbedo;
uniform float uAlpha;
uniform vec3 uEmissive;
uniform float uEmissiveIntensity;
uniform float uGlass;
uniform float uHighlight;
uniform vec3 uCamPos;
uniform vec3 uDirLightDir;
uniform vec3 uDirLightColor;
uniform float uExposure;
void main() {
    vec3 N = normalize(vNormal);
    if (!gl_FrontFacing) N = -N;
    vec3 V = normalize(uCamPos - vWorldPos);
    vec3 L = normalize(-uDirLightDir);
    float nDotL = max(dot(N, L), 0.0);
    vec3 color = uAlbedo * (0.38 + 0.9 * nDotL) * clamp(uDirLightColor, 0.0, 1.2);
    color += uEmissive * uEmissiveIntensity;
    if (uHighlight > 0.001) color += vec3(1.0, 0.62, 0.12) * uHighlight * 0.22;
    float alpha = uAlpha;
    if (uGlass > 0.5) {
        float fres = pow(1.0 - max(dot(N, V), 0.0), 3.0);
        alpha = clamp(alpha + fres * 0.62, 0.0, 0.94);
    }
    color = pow(clamp(color * uExposure * 0.8, 0.0, 1.0), vec3(0.4545));
    fragColor = vec4(color, alpha);
}
"""
}
