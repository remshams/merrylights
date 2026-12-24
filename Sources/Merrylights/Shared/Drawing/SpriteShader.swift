/// The program that the graphics chip runs for each sprite.
///
/// macOS compiles it when the app starts, so building the app doesn't need Xcode's separate Metal toolchain.
enum SpriteShader {
    /// `Sprite.Kind` in the shader's language, so both sides agree on the numbers.
    private static let kinds = Sprite.Kind.allCases.map { "\($0) = \($0.rawValue)" }.joined(separator: ", ")

    /// The fields of `Sprite` in the shader's language. A type that isn't listed stops the shader from compiling.
    private static let fields = Mirror(reflecting: Sprite.disc(at: .zero, radius: 0, color: SIMD4())).children
        .map { field in
            let type =
                switch field.value {
                case is SIMD2<Float>: "float2"
                case is SIMD4<Float>: "float4"
                case is UInt32: "uint"
                default: "\(type(of: field.value))"
                }
            return "\(type) \(field.label ?? "");"
        }
        .joined(separator: " ")

    static let source = """
        #include <metal_stdlib>
        using namespace metal;
        // A kind without a case doesn't compile.
        #pragma clang diagnostic error "-Wswitch"

        enum class Kind : uint { \(kinds) };

        struct Sprite { \(fields) };

        struct Corner {
            float4 position [[position]];
            float2 place;  // Points from the middle of the sprite, before it turns.
            float2 halfSize [[flat]];
            float2 data [[flat]];
            float4 color [[flat]];
            uint kind [[flat]];
            uint slice [[flat]];
        };

        vertex Corner placeSprite(uint index [[vertex_id]], uint number [[instance_id]],
                                  const device Sprite *sprites [[buffer(0)]],
                                  constant float4 &screen [[buffer(1)]]) {
            Sprite sprite = sprites[number];
            float2 place = (float2(index & 1, index >> 1) * 2 - 1) * sprite.halfSize;
            float2 turned = float2(place.x * sprite.axis.x - place.y * sprite.axis.y,
                                   place.x * sprite.axis.y + place.y * sprite.axis.x);
            float2 spot = (sprite.center + turned) / screen.xy * 2 - 1;
            return {float4(spot.x, -spot.y, 0, 1), place, sprite.halfSize,
                    sprite.data, sprite.color, sprite.kind, sprite.slice};
        }

        // Colors are multiplied by their opacity. `cover` is how much of the background disappears.
        struct Paint {
            float4 color [[color(0), index(0)]];
            float4 cover [[color(0), index(1)]];
        };

        static float4 over(float4 top, float4 bottom) { return top + bottom * (1 - top.a); }
        static float4 paint(float3 color, float opacity) { return float4(color * opacity, opacity); }
        // How much of a pixel lies inside an edge that is `depth` points away.
        static float inside(float depth, float scale) { return saturate(depth * scale + 0.5); }

        // How far settled snow reaches below the edge it lies on.
        constant float overlap = 1.5;

        // Settled snow `above` the edge it lies on, between `floor` and `height`. `top` is where the shading starts.
        static float4 settled(float above, float height, float floor, float top, float scale) {
            float deep = saturate((top - above) / (top + overlap)) * 2;
            float3 light = float3(1), middle = float3(0.894, 0.937, 0.98), dark = float3(0.769, 0.851, 0.933);
            float3 snow = deep < 1 ? mix(light, middle, deep) : mix(middle, dark, deep - 1);
            float bottom = inside(above - floor, scale);
            // A blue rim keeps the snow visible on white windows.
            return over(paint(snow, inside(height - above, scale) * bottom),
                        paint(float3(0.486, 0.612, 0.761), 0.5 * inside(height + 0.8 - above, scale) * bottom));
        }

        fragment Paint paintSprite(Corner in [[stage_in]], constant float4 &screen [[buffer(1)]],
                                   texture2d_array<float> sheet [[texture(0)]]) {
            constexpr sampler smooth(filter::linear, address::clamp_to_edge);
            constexpr sampler hard(filter::nearest, address::clamp_to_edge);
            float scale = screen.z;
            auto inside = [scale](float depth) { return ::inside(depth, scale); };
            float4 color = 0;

            switch (Kind(in.kind)) {
            case Kind::disc:
                color = paint(in.color.rgb, in.color.a * inside(in.data.x - length(in.place)));
                break;
            case Kind::flake: {
                // The faint blue rim keeps it visible on white windows.
                float depth = in.data.x - length(in.place);
                color = over(paint(in.color.rgb, in.color.a * inside(depth)),
                             paint(float3(0.424, 0.561, 0.722), in.color.a * 0.35 * inside(depth + 0.5)));
                break;
            }
            case Kind::image: {
                float2 spot = in.place / in.halfSize * 0.5 + 0.5;
                color = (screen.w > 0 ? sheet.sample(hard, spot, in.slice) : sheet.sample(smooth, spot, in.slice))
                    * in.color.a * step(spot.x, in.data.x);
                break;
            }
            case Kind::glow: {
                float far = length(in.place / in.halfSize);
                float light = far < 0.35 ? mix(0.75, 0.28, far / 0.35) : mix(0.28, 0.0, saturate((far - 0.35) / 0.65));
                color = paint(in.color.rgb, light * in.color.a);
                return {color, float4(0)};
            }
            case Kind::wire: {
                float side = abs(in.place.y);
                if (in.data.y > 0) {
                    color = paint(float3(0, 0.4, 0.2), inside(1 - side));
                    break;
                }
                // Light threads, 5 points long and 4 apart, twist around the dark cable.
                float along = fmod(in.data.x + in.place.x, 9);
                float twist = along < 7 ? min(along, 5 - along) : along - 9;
                color = paint(float3(0), 0.35 * inside(2.1 - side));
                color = over(paint(float3(0.047, 0.29, 0.169), inside(1.5 - side)), color);
                color = over(paint(float3(0.247, 0.682, 0.416), inside(0.7 - side) * inside(twist)), color);
                break;
            }
            case Kind::ray: {
                float down = in.place.y / in.halfSize.y * 0.5 + 0.5;
                float3 tip = float3(uint3(in.slice >> 16, in.slice >> 8, in.slice) & 255) / 255;
                float4 high = paint(tip, in.color.a * 0.5), low = paint(in.color.rgb, in.color.a);
                color = down < 0.35 ? high * (down / 0.35)
                    : down < 0.86 ? mix(high, low, (down - 0.35) / 0.51) : low * ((1 - down) / 0.14);
                return {color, float4(0)};
            }
            case Kind::sparkle: {
                // One edge, from the tip of a point to the notch beside it, stands for all eight.
                float2 spot = float2(max(abs(in.place.x), abs(in.place.y)), min(abs(in.place.x), abs(in.place.y)));
                float2 tip = float2(in.data.x, 0), notch = float2(in.data.y * 0.7071);
                float2 edge = normalize(notch - tip);
                color = paint(in.color.rgb,
                              in.color.a * inside(dot(spot - tip, float2(-edge.y, edge.x))));
                break;
            }
            case Kind::line: {
                float past = max(abs(in.place.x) - in.data.x, 0.0);
                color = paint(in.color.rgb, in.color.a * inside(in.data.y - length(float2(past, in.place.y))));
                break;
            }
            case Kind::streak: {
                float2 shape = float2(as_type<half2>(in.slice));
                float thickness = shape.y, reach = thickness * \(Sprite.streakGlow);
                float2 head = float2(shape.x, 0), pull = in.data;
                // Short straight pieces stand for the curve, because a formula for its distance fails at tight turns.
                // This many stay within a third of a point of it.
                int pieces = int(clamp(ceil(sqrt(length(pull) * 1.5)), 2.0, 24.0));
                float far = 1e9, passed = 0, spot = 0;
                float2 from = -head;
                for (int piece = 1; piece <= pieces; piece++) {
                    float time = piece / float(pieces), left = 1 - time;
                    float2 to = (time * time - left * left) * head + 2 * left * time * pull;
                    float2 way = to - from, arm = in.place - from;
                    float part = saturate(dot(arm, way) / max(dot(way, way), 1e-6));
                    float distance = length(arm - way * part), size = length(way);
                    if (distance < far) { far = distance; spot = passed + size * part; }
                    passed += size;
                    from = to;
                }
                float near = spot / max(passed, 1e-3);  // 0 at the tail and 1 at the spark.
                float light = near * (0.35 + 0.65 * near) * in.color.a;
                float width = thickness * mix(0.4, 1.0, near);
                // A deeper rim keeps the trail visible on white windows and looks like an ember on dark ones.
                float rim = saturate(1 - (far - width) / 1.8) * light * 0.6;
                float3 hot = mix(in.color.rgb, float3(1, 0.96, 0.82), 0.75 * near * near * saturate(1 - far / width));
                color = over(paint(hot, inside(width - far) * min(1.0, light * 1.25)),
                             paint(in.color.rgb * in.color.rgb * 0.85, rim));
                float glow = pow(saturate(1 - far / reach), 3.0) * light * 0.3;
                return {over(color, paint(in.color.rgb, glow)), float4(color.a)};
            }
            case Kind::drift: {
                float across = in.place.x / in.halfSize.x * 0.5 + 0.5;
                float height = mix(mix(in.color.x, in.color.y, across), mix(in.color.y, in.color.z, across), across);
                color = settled(in.data.x - in.place.y, height, -overlap, in.data.y, scale);
                break;
            }
            case Kind::driftCorner: {
                // The snow lies at a right angle to the edge, so it is measured from the middle of the arc.
                float2 shape = float2(as_type<half2>(in.slice));
                float radius = shape.x, steepest = shape.y;
                float2 arm = float2(abs(in.data.x + in.place.x), in.halfSize.y - in.place.y);
                float angle = atan2(arm.x, arm.y);
                // A curve through the four heights. `along` is 0 at the side of the window and 3 where the edge is level.
                float along = 3 - 3 * sin(angle);
                float4 away = along - float4(0, 1, 2, 3);
                float height = dot(in.color, float4(away.y * away.z * away.w / -6, away.x * away.z * away.w / 2,
                                                    away.x * away.y * away.w / -2, away.x * away.y * away.z / 6));
                // Where the edge gets too steep, the snow ends in a round nose 3 points long.
                float nose = saturate((steepest - angle) * radius / 3);
                nose = sqrt(nose * (2 - nose));
                color = settled(length(arm) - radius, mix(-0.4, height, nose), mix(-0.4, -overlap, nose), in.data.y, scale)
                    * step(angle, steepest);
            }
            }
            return {color, float4(color.a)};
        }
        """
}
