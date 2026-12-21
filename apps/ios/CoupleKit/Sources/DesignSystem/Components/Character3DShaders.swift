/// 원본 뷰어의 GLSL 셰이더를 Metal로 옮긴 것.
/// Android의 `Character3DShaders.kt`와 같은 식을 쓰므로 함께 고친다.
enum Character3DShaders {
  static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Vertex {
      packed_float3 position;
      packed_float3 normal;
      packed_float4 props;
    };

    struct Uniforms {
      float4 right;
      float4 up;
      float4 eye;     // xyz, w: span
      float4 press;   // 베개 x, z, 세기, 눈 몰림
      float4 motion;  // 오른쪽 귀, 왼쪽 귀, 시선 x, z
      float4 extra;   // 고양이 여부, 꼬리
    };

    struct Varyings {
      float4 position [[position]];
      float3 normal;
      float3 world;
      float3 base;
      float4 props;
      float fibre;
      int part [[flat]];
    };

    static float2x2 rot(float a) {
      float c = cos(a), s = sin(a);
      return float2x2(float2(c, s), float2(-s, c));
    }

    static float frontY(float x, float z) {
      float t = (z - 333.) / 141.;
      float r = sqrt(max(.05, 1. - pow(abs(t), t >= 0. ? 2.06 : 2.38))) * (1. - .096 * t);
      float side = abs(x) / (172. * r);
      return 1. + 8. * t - 148. * r * sqrt(max(.04, 1. - side * side));
    }

    static float edgeZ(float d, float r) {
      float a = r * (1. - .64 * (1. - smoothstep(-10., 9., d)));
      return 318. + 11.65 * a - 1.6 + (1.08 - .52 * a) * d;
    }

    static float squeeze(float2 xy, float4 press) {
      float2 d = xy - press.xy;
      float r = dot(d, d);
      float f = smoothstep(0., 25., xy.y) * (1. - smoothstep(92., 139., abs(xy.x)))
        * (1. - smoothstep(176., 211., xy.y));
      return f * press.z * (37. * exp(-r / 1360.) - 6. * exp(-r / 5700.));
    }

    vertex Varyings character_vertex(
      const device Vertex* vertices [[buffer(0)]],
      constant Uniforms& u [[buffer(1)]],
      constant int& hair [[buffer(2)]],
      uint index [[vertex_id]]
    ) {
      Vertex in = vertices[index];
      float3 p = in.position;
      float3 n = normalize(float3(in.normal));
      float4 props = in.props;
      float4 press = u.press;
      float cat = u.extra.x;
      int id = int(props.x + .5);

      Varyings out;
      out.base = p;
      out.props = props;
      out.part = id;
      out.fibre = hair == 1 ? props.w : 0.;

      if (id == 4 || id == 5) {
        float s = sign(p.x);
        float2 pivot = mix(float2(62. * s, 435.), float2(88. * s, 448.), cat);
        float t = smoothstep(395., 480., p.z);
        float2x2 r = rot((s < 0. ? u.motion.x : u.motion.y) * t);
        p.xz = pivot + r * (p.xz - pivot);
        n.xz = r * n.xz;
      }
      if (id == 16) { p -= float3(4., 26., 5.); }
      if (id == 8) { p.x -= sign(p.x) * smoothstep(-178., -57., p.y) * 13.; }
      if (id == 10) {
        p.z -= 1.9;
        float2 pivot = float2(173., 42.);
        float2x2 r = rot(u.extra.y * smoothstep(137., 243., p.x));
        p.xz = pivot + r * (p.xz - pivot);
        n.xz = r * n.xz;
      }
      if (id == 12) {
        float dx = abs(p.x) - 58.;
        p.x += mix(u.motion.z, -sign(p.x) * 16., press.w);
        float e = min(1., abs(abs(p.x) - 58.) / 36.5);
        float r = .74 * e * e - .08 * e * e * e * e;
        float h = 12.35 * pow(max(0., 1. - pow(e, 2.9)), 1. / 2.9);
        float halfH = 14.2 * sqrt(max(0., 1. - dx * dx / (14.3 * 14.3)));
        float centerZ = 317.3 + u.motion.w;
        p.z = mix(max(edgeZ(-h, r), centerZ - halfH), min(edgeZ(h, r), centerZ + halfH), props.z);
        p.y = frontY(p.x, p.z) - 1.58;
      }
      if (id == 15) {
        p.z = max(.2, p.z - 3. * (1. - smoothstep(0., 44., p.z)));
        if (press.z > 0.) {
          float2 q = p.xz;
          float f = 1. - smoothstep(-203., -151., p.y);
          float h = squeeze(q, press);
          float2 g = float2(
            squeeze(q + float2(.7, 0.), press) - squeeze(q - float2(.7, 0.), press),
            squeeze(q + float2(0., .7), press) - squeeze(q - float2(0., .7), press)) / 1.4;
          p.y += f * h;
          p.xz += g * f * 3.;
          n = normalize(n + float3(g.x, 0., g.y) * f);
          p.z *= 1. - .042 * press.z;
          p.x *= 1. + .017 * press.z;
        }
      }

      out.normal = n;
      out.world = p;
      float3 q = p - float3(0., 0., 323.4 - 62. * max(0., u.eye.z - .04));
      float scale = 2. / u.eye.w;
      // Metal의 깊이 범위(0~1)에 맞춘다.
      float depth = -dot(u.eye.xyz, q) * .00132;
      out.position = float4(
        dot(u.right.xyz, q) * scale, dot(u.up.xyz, q) * scale, depth * .5 + .5, 1.);
      return out;
    }

    static float hash(float3 p) {
      p = fract(p * float3(.1031, .103, .0973));
      p += dot(p, p.yzx + 33.33);
      return fract((p.x + p.y) * p.z);
    }

    static float noise(float3 p) {
      float3 i = floor(p), s = fract(p);
      s = s * s * (3. - 2. * s);
      float2 v = mix(
        float2(hash(i), hash(i + float3(0, 0, 1))),
        float2(hash(i + float3(1, 0, 0)), hash(i + float3(1, 0, 1))), s.x);
      float2 w = mix(
        float2(hash(i + float3(0, 1, 0)), hash(i + float3(0, 1, 1))),
        float2(hash(i + float3(1, 1, 0)), hash(i + float3(1, 1, 1))), s.x);
      float2 r = mix(v, w, s.y);
      return mix(r.x, r.y, s.z);
    }

    fragment float4 character_fragment(
      Varyings in [[stage_in]],
      constant Uniforms& u [[buffer(1)]],
      constant int& hair [[buffer(2)]]
    ) {
      int part = in.part;
      float3 P = in.world;
      float4 M = in.props;
      float4 press = u.press;
      float cat = u.extra.x;
      float3 n = normalize(in.normal), view = normalize(u.eye.xyz);
      if (part == 17 && dot(n, view) < 0.) { n = -n; }

      float facing = saturate(dot(n, view));
      float rim = pow(1. - facing, 2.45);
      float3 key = normalize(float3(-.49, -.56, .82));
      float l = dot(n, key), f = dot(n, normalize(float3(.85, -.62, .35)));
      float diff = .785 + .182 * l + .132 * f + .084 * n.z + .079 * max(0., n.y);
      float contact = mix(.59, 1., smoothstep(0., 19., P.z));
      float ao = pow(clamp(M.y, .14, 1.), .62);
      float micro = hash(floor(in.base * 2.8)) - .5;
      float nap = noise(in.base * .69) - .5;
      float fleck = nap * .069 + micro * .049;
      float glint = pow(saturate(dot(n, normalize(view + key))), 22.);
      float3 c;
      float opacity = 1.;

      if (part == 11) {
        c = float3(.925, .905, .88);
      } else if (part == 12) {
        c = float3(.138, .122, .116);
      } else if (part == 13) {
        c = mix(float3(.16, .135, .128), float3(.19, .127, .1), cat) * diff + .15 * glint
          + .038 * rim;
      } else if (part == 17) {
        float2 uv = M.zw;
        float row = floor((uv.y - 15.) / 58. + .5);
        float x = uv.x + row * 35. - 16. + 41.;
        float2 gap = float2(x - 82. * floor(x / 82.) - 41., uv.y - 15. - row * 58.);
        float dotMask = 1. - smoothstep(10., 13.6, length(gap) + nap * 3.5);
        float3 cotton = mix(float3(.747, .852, .968), float3(.357, .619, .916), dotMask * .88);
        float sky = .824 + .127 * n.z - .018 * n.y + .073 * max(0., l);
        float body = 1. - .27 * exp(-abs(length(P.xy) - 156.) / 29.)
          * (1. - smoothstep(0., 198., P.z));
        float lower = .60 + .4 * smoothstep(0., 29., P.z);
        float shadow = 1. - .22
          * (1. - smoothstep(8., 62., length(float2(abs(P.x) - 125., P.z - 220.))))
          * (1. - smoothstep(-151., -52., P.y));
        c = cotton * sky * body * lower * shadow + fleck + .035 * rim;
      } else {
        float3 tint = mix(float3(.33, .31, .307), float3(.407, .345, .313), cat);
        float edge = part == 4 || part == 5 || part == 3 ? .097 : .40;
        if (part == 5 || part == 4) {
          tint = mix(tint, float3(.365, .346, .375), smoothstep(4.14, 4.85, M.x));
        }
        if (part == 14) { edge = .055; tint *= .84; }
        if (part == 15) {
          tint = float3(.961, .953, .938);
          edge = .058;
          diff = .858 + .091 * l + .058 * f + .02 * n.z;
        }
        if (part == 16) {
          tint = float3(.475, .534, .94);
          edge = .089;
          diff = .91 + .126 * l + .1 * f;
        }
        float cheek = .57 + .43 * max(0., n.z + .25);
        float accent = edge * (.64 * rim + .46 * pow(1. - facing, 1.4)) * cheek;
        float seams = 1.;
        if (part == 1) {
          if (in.base.y < 0.) { diff += .056 * smoothstep(.1, .85, -n.y); }
          seams *= .60 + .40 * smoothstep(205., 270., P.z);
        }
        if (part == 6 || part == 7) { seams *= .76 + .24 * smoothstep(196., 224., -P.y); }
        if (part == 15) {
          float2 q = in.base.xz - press.xy;
          seams *= 1. - .24 * press.z * exp(-dot(q, q) / 1120.)
            * (1. - smoothstep(-205., -160., P.y));
          seams *= 1. - .065 * exp(-abs(P.z - 6.) / 10.);
          contact = mix(.77, 1., smoothstep(0., 10., P.z));
          fleck *= .7;
        }
        if (part == 16) { ao = .97 + .03 * ao; }
        c = (tint * diff + float3(accent) + fleck) * ao * seams * contact;
        if (hair == 1) {
          float v = hash(floor(in.base * 1.36));
          c += (M.z - .5) * .092 + in.fibre * .026 + v * .02;
          opacity = (.75 - .48 * in.fibre) * (.88 + M.z * .1);
        }
      }
      return float4(c, opacity);
    }

    struct GroundVaryings {
      float4 position [[position]];
      float2 uv;
      float2 edge;
    };

    vertex GroundVaryings ground_vertex(
      constant Uniforms& u [[buffer(1)]],
      uint index [[vertex_id]]
    ) {
      const float2 corners[4] = {
        float2(-1., -1.), float2(1., -1.), float2(-1., 1.), float2(1., 1.)
      };
      GroundVaryings out;
      out.uv = corners[index] * 460.;
      float3 q = float3(out.uv, -323.4 + 62. * max(0., u.eye.z - .04));
      float x = dot(q, u.right.xyz);
      float y = dot(q, u.up.xyz) - dot(q.xy, u.eye.xy) * max(0., .060 - u.eye.z);
      out.edge = float2(x, y) * 2. / u.eye.w;
      out.position = float4(out.edge, 0., 1.);
      return out;
    }

    static float blob(float2 uv, float2 center, float2 width) {
      float2 q = (uv - center) / width;
      return exp(-dot(q, q));
    }

    fragment float4 ground_fragment(
      GroundVaryings in [[stage_in]],
      constant Uniforms& u [[buffer(1)]]
    ) {
      float s = .34 * blob(in.uv, float2(0., 0.), float2(256., 265.))
        + .12 * blob(in.uv, float2(0., 0.), float2(295., 130.))
        + .36 * blob(in.uv, float2(0., -171.), float2(162., 36.))
        + .48 * blob(in.uv, float2(150., -183.), float2(60., 43.))
        + .48 * blob(in.uv, float2(-150., -183.), float2(60., 43.))
        + u.extra.x * .28 * blob(in.uv, float2(245., -163.), float2(79., 51.));
      float fade = (1. - smoothstep(296., 400., length(in.uv)))
        * (1. - smoothstep(.86, 1., abs(in.edge.x)));
      return float4(.12, .07, .04, s * fade);
    }
    """
}
