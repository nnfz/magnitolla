import sbox.pass.v1;

[Engine( EngineResource.FrameBufferCopy ), Srgb] Texture2D Frame;
[Attribute( "FrameBufferCopyRectangle" )] float4 FrameRect = float4( 0.0, 0.0, 1.0, 1.0 );

// Screen panel rect in screen pixels, set by HeadUnitPixelOverlay so the grid
// lines up with the panel instead of the viewport origin.
[Attribute( "ScreenOrigin" )] float2 ScreenOrigin = float2( 0.0, 0.0 );
[Attribute( "ScreenSize" )] float2 ScreenSize = float2( 640.0, 160.0 );

// Сила размытия в экранных пикселях. 0 выключает, разумный максимум около 1.2.
[Attribute( "BlurSigma" )] float BlurSigma = 0.5;

float2 PixelGrid = float2( 580.0, 200.0 );

[TwoSided, NoDepthWrite, ShaderFlag( "bWantsFBCopyTexture" )]
[shader( "pixel" )]
float4 MainPs( UiInput i ) : SV_Target0
{
	float2 ndc = i.vPositionSs.xy / i.vPositionSs.w;
	float2 screenUv = float2( ndc.x, -ndc.y ) * 0.5 + 0.5;

	// Whole pixels per cell. A fractional cell straddles framebuffer texels, and the texel
	// it straddles reads dark, which is the line between blocks.
	float2 cellPx = max( round( ScreenSize / PixelGrid ), 1.0 );
	float2 origin = round( ScreenOrigin );
	float2 lastIndex = max( ceil( ScreenSize / cellPx ) - 1.0, 0.0 );

	// направление и масштаб UV берём из производных, знаки угадывать не нужно
	float2 uvDx = ddx( screenUv );
	float2 uvDy = ddy( screenUv );

	// An 8-bit panel layer decodes the grab to linear on sample. A float grab stays gamma encoded.
	bool decode = g_bUIFrameGrabEncoded && !g_bUIInPanelLayer;

	float sigma = max( BlurSigma, 0.01 );
	float3 sum = float3( 0.0, 0.0, 0.0 );
	float weightSum = 0.0;

	// Гаусс 5x5 по уже пикселизированной картинке
	for ( int y = -2; y <= 2; y++ )
	{
		for ( int x = -2; x <= 2; x++ )
		{
			float2 offset = float2( x, y );
			float weight = exp( -dot( offset, offset ) / ( 2.0 * sigma * sigma ) );

			// в какой блок попадает этот сэмпл (не выходя за края панели)
			float2 index = floor( ( i.vPositionPs.xy + offset - origin ) / cellPx );
			index = clamp( index, 0.0, lastIndex );

			// всегда попадаем в центр текселя, а не на границу
			float2 centerPx = floor( origin + ( index + 0.5 ) * cellPx ) + 0.5;

			float2 delta = centerPx - i.vPositionPs.xy;
			float2 centerUv = screenUv + uvDx * delta.x + uvDy * delta.y;
			centerUv *= FrameRect.zw;

			float3 tap = Frame.SampleLevel( g_sPointClamp, centerUv, 0 ).rgb;

			// переводим в linear до смешивания, иначе блюр темнит переходы
			if ( decode )
				tap = SrgbGammaToLinear( tap );

			sum += tap * weight;
			weightSum += weight;
		}
	}

	return UIEncodeOutput( float4( sum / weightSum, 1.0 ) );
}
