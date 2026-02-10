Shader "Custom/13_02GaussianBlur"
{
    Properties
    {
        // カーネルのピクセルごとの幅（UV空間での刻み）
        _StepWidth("ブラー密度", Range(0.001, 0.02)) = 0.005
        // ガウス関数のシグマの値（UV空間）
        _Sigma("ブラー強度", Range(0.0001, 0.05)) = 0.01
    }

    SubShader
    {
        // URPの使用を宣言
        Tags { "RenderPipeline" = "UniversalPipeline" }

        Pass
        {
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma editor_sync_compilation

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _StepWidth;   // ← Propertiesと同じ名前/大小文字にする
                float _Sigma;
            CBUFFER_END

            float Gaussian(float x, float sigma)
            {
                sigma = max(sigma, 0.0001);          // ゼロ除算回避
                return exp(-(x * x) / (2 * sigma * sigma));
            }

            half4 Frag(Varyings IN) : SV_Target
            {
                half4 output = half4(0, 0, 0, 0);
                float totalWeight = 0;

                // ガウスの有効範囲をざっくり 3σ
                float kernelRadius = 3.0 * _Sigma;

                // 回り込み防止用（UVの端でサンプルが外に出ないように）
                float2 margin = _BlitTexture_TexelSize.xy * 0.5;

                // 範囲で二重ループ
                for (float y = -kernelRadius; y <= kernelRadius; y += _StepWidth)
                {
                    for (float x = -kernelRadius; x <= kernelRadius; x += _StepWidth)
                    {
                        float2 drawUV = IN.texcoord;
                        float2 pickUV = IN.texcoord + float2(x, y);

                        pickUV = clamp(pickUV, margin, 1.0 - margin);

                        float d = distance(drawUV, pickUV);
                        float weight = Gaussian(d, _Sigma);

                        half4 color = SAMPLE_TEXTURE2D(_BlitTexture, sampler_LinearClamp, pickUV);

                        output += color * weight;
                        totalWeight += weight;
                    }
                }

                output /= max(totalWeight, 0.0001);
                output.a = 1;
                return output;
            }
            ENDHLSL
        }
    }
}
