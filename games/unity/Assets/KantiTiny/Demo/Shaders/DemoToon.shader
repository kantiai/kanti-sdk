// Two-tone shading with a soft rim. The light is fixed, so the scene looks the same
// in the Built-in Render Pipeline and in URP and needs no light or skybox.
Shader "Kanti Tiny/Demo Toon"
{
    Properties
    {
        _Color ("Light side", Color) = (1, 1, 1, 1)
        _Shade ("Dark side", Color) = (0.5, 0.5, 0.5, 1)
        _Rim ("Rim", Range(0, 1)) = 0.2
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" }
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            fixed4 _Color;
            fixed4 _Shade;
            half _Rim;

            struct v2f
            {
                float4 pos : SV_POSITION;
                half3 normal : TEXCOORD0;
                float3 view : TEXCOORD1;
            };

            v2f vert (appdata_base v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.normal = UnityObjectToWorldNormal(v.normal);
                o.view = _WorldSpaceCameraPos - mul(unity_ObjectToWorld, v.vertex).xyz;
                return o;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                half3 n = normalize(i.normal);
                half lit = smoothstep(0.3, 0.75, dot(n, normalize(half3(-0.45, 0.75, -0.5))) * 0.5 + 0.5);
                half rim = pow(1 - saturate(dot(n, normalize(i.view))), 3) * _Rim;
                return fixed4(lerp(_Shade.rgb, _Color.rgb, lit) + rim, 1);
            }
            ENDCG
        }
    }
}
