import AppKit
import Metal
import MetalKit

/// GPU-accelerated renderer using Metal for interactive shader-based animations.
/// Supports custom particle effects and physics-reactive visuals.
final class MetalRenderer: NSObject, RenderEngine, MTKViewDelegate {

    // MARK: - Properties

    private let device: MTLDevice
    private let commandQueue: MTLCommandQueue
    private let mtkView: MTKView
    private var pipelineState: MTLRenderPipelineState?
    private var startTime: Date = Date()
    private(set) var isPlaying: Bool = false

    // MARK: - RenderEngine

    var view: NSView { mtkView }

    // MARK: - Vertex Data

    /// Full-screen quad vertices (position + texcoord).
    private let vertices: [Float] = [
        // positions     // texcoords
        -1.0,  1.0, 0.0,  0.0, 0.0,
        -1.0, -1.0, 0.0,  0.0, 1.0,
         1.0, -1.0, 0.0,  1.0, 1.0,
        -1.0,  1.0, 0.0,  0.0, 0.0,
         1.0, -1.0, 0.0,  1.0, 1.0,
         1.0,  1.0, 0.0,  1.0, 0.0,
    ]

    private var vertexBuffer: MTLBuffer?

    // MARK: - Metal Shader Source

    /// Particle animation shader compiled at runtime.
    private static let shaderSource = """
    #include <metal_stdlib>
    using namespace metal;

    struct VertexIn {
        float3 position [[attribute(0)]];
        float2 texcoord [[attribute(1)]];
    };

    struct VertexOut {
        float4 position [[position]];
        float2 texcoord;
    };

    struct Uniforms {
        float time;
        float2 resolution;
    };

    vertex VertexOut vertex_main(
        uint vertexID [[vertex_id]],
        constant float *vertices [[buffer(0)]],
        constant Uniforms &uniforms [[buffer(1)]]
    ) {
        VertexOut out;
        uint idx = vertexID * 5;
        out.position = float4(vertices[idx], vertices[idx+1], vertices[idx+2], 1.0);
        out.texcoord = float2(vertices[idx+3], vertices[idx+4]);
        return out;
    }

    // Animated particle field with transparency
    fragment float4 fragment_main(
        VertexOut in [[stage_in]],
        constant Uniforms &uniforms [[buffer(0)]]
    ) {
        float2 uv = in.texcoord;
        float t = uniforms.time;

        // Generate particles
        float alpha = 0.0;
        float3 color = float3(0.0);

        for (int i = 0; i < 12; i++) {
            float fi = float(i);
            float speed = 0.3 + fi * 0.05;
            float2 center = float2(
                0.5 + 0.35 * sin(t * speed + fi * 1.7),
                0.5 + 0.35 * cos(t * speed * 0.8 + fi * 2.3)
            );

            float dist = length(uv - center);
            float size = 0.015 + 0.008 * sin(t + fi);
            float glow = size / (dist + 0.001);
            glow = clamp(glow, 0.0, 1.0);
            glow = pow(glow, 3.0);

            // Color variation per particle
            float3 particleColor = float3(
                0.5 + 0.5 * sin(fi * 0.7 + 0.0),
                0.5 + 0.5 * sin(fi * 0.7 + 2.1),
                0.5 + 0.5 * sin(fi * 0.7 + 4.2)
            );

            color += particleColor * glow;
            alpha += glow;
        }

        alpha = clamp(alpha, 0.0, 1.0);
        color = clamp(color, 0.0, 1.0);

        return float4(color, alpha * 0.8);
    }
    """

    // MARK: - Uniform Buffer

    private struct Uniforms {
        var time: Float = 0
        var resolution: SIMD2<Float> = .zero
    }

    private var uniformBuffer: MTLBuffer?

    // MARK: - Init

    /// Use `MetalRenderer.create()` factory method instead of direct init.
    private override init() {
        fatalError("Use MetalRenderer.create() instead")
    }

    private init(device: MTLDevice, commandQueue: MTLCommandQueue) {
        self.device = device
        self.commandQueue = commandQueue
        self.mtkView = MTKView()

        super.init()

        configureMTKView()
        buildPipeline()
        buildBuffers()
    }

    /// Factory method that returns nil if Metal is not available.
    static func create() -> MetalRenderer? {
        guard let device = MTLCreateSystemDefaultDevice() else {
            print("[AnimaEngine] Metal is not available on this device.")
            return nil
        }
        guard let commandQueue = device.makeCommandQueue() else {
            return nil
        }
        return MetalRenderer(device: device, commandQueue: commandQueue)
    }

    // MARK: - Setup

    private func configureMTKView() {
        mtkView.device = device
        mtkView.delegate = self
        mtkView.colorPixelFormat = .bgra8Unorm
        mtkView.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        mtkView.layer?.isOpaque = false
        mtkView.isPaused = true
        mtkView.enableSetNeedsDisplay = false
        mtkView.preferredFramesPerSecond = 60
    }

    private func buildPipeline() {
        do {
            let library = try device.makeLibrary(source: MetalRenderer.shaderSource, options: nil)
            let vertexFunction = library.makeFunction(name: "vertex_main")
            let fragmentFunction = library.makeFunction(name: "fragment_main")

            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.vertexFunction = vertexFunction
            descriptor.fragmentFunction = fragmentFunction
            descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm

            // Enable alpha blending for transparency
            descriptor.colorAttachments[0].isBlendingEnabled = true
            descriptor.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
            descriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
            descriptor.colorAttachments[0].sourceAlphaBlendFactor = .one
            descriptor.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha

            pipelineState = try device.makeRenderPipelineState(descriptor: descriptor)
        } catch {
            print("[AnimaEngine] Failed to build Metal pipeline: \(error)")
        }
    }

    private func buildBuffers() {
        vertexBuffer = device.makeBuffer(
            bytes: vertices,
            length: vertices.count * MemoryLayout<Float>.stride,
            options: .storageModeShared
        )

        var uniforms = Uniforms()
        uniformBuffer = device.makeBuffer(
            bytes: &uniforms,
            length: MemoryLayout<Uniforms>.stride,
            options: .storageModeShared
        )
    }

    // MARK: - RenderEngine

    func load(assetURL: URL) async throws {
        // MetalRenderer doesn't use file assets; it generates content via shaders.
        // This is a no-op but conforms to the protocol.
        startTime = Date()
    }

    func play() {
        isPlaying = true
        startTime = Date()
        mtkView.isPaused = false
    }

    func pause() {
        isPlaying = false
        mtkView.isPaused = true
    }

    func setLooping(_ enabled: Bool) {
        // Metal renderer always loops by nature (continuous draw).
    }

    /// Manual draw trigger for testing.
    func draw() {
        draw(in: mtkView)
    }

    // MARK: - MTKViewDelegate

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        // Update resolution uniform
        if let ptr = uniformBuffer?.contents().bindMemory(to: Uniforms.self, capacity: 1) {
            ptr.pointee.resolution = SIMD2<Float>(Float(size.width), Float(size.height))
        }
    }

    func draw(in view: MTKView) {
        guard isPlaying,
              let pipelineState,
              let drawable = view.currentDrawable,
              let renderPassDescriptor = view.currentRenderPassDescriptor else {
            return
        }

        // Update time uniform
        let elapsed = Float(Date().timeIntervalSince(startTime))
        if let ptr = uniformBuffer?.contents().bindMemory(to: Uniforms.self, capacity: 1) {
            ptr.pointee.time = elapsed
            ptr.pointee.resolution = SIMD2<Float>(
                Float(view.drawableSize.width),
                Float(view.drawableSize.height)
            )
        }

        renderPassDescriptor.colorAttachments[0].loadAction = .clear
        renderPassDescriptor.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)

        guard let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else {
            return
        }

        encoder.setRenderPipelineState(pipelineState)
        encoder.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
        encoder.setVertexBuffer(uniformBuffer, offset: 0, index: 1)
        encoder.setFragmentBuffer(uniformBuffer, offset: 0, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6)
        encoder.endEncoding()

        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
