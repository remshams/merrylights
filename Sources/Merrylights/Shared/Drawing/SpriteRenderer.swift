import Metal
import QuartzCore

/// Draws sprite batches with Metal.
final class SpriteRenderer {
    /// Nil on a Mac without a usable graphics chip, which then shows no lights and no snow.
    static let shared = SpriteRenderer()
    static let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

    let device: any MTLDevice
    private let queue: any MTLCommandQueue
    private let pipeline: any MTLRenderPipelineState
    /// Stands in when a batch shows no images.
    private let emptyTexture: any MTLTexture

    private init?() {
        let blank = MTLTextureDescriptor()
        blank.textureType = .type2DArray
        blank.pixelFormat = .bgra8Unorm
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
            let emptyTexture = device.makeTexture(descriptor: blank)
        else { return nil }
        do {
            let library = try device.makeLibrary(source: SpriteShader.source, options: nil)
            let shape = MTLRenderPipelineDescriptor()
            shape.vertexFunction = library.makeFunction(name: "placeSprite")
            shape.fragmentFunction = library.makeFunction(name: "paintSprite")
            let target = shape.colorAttachments[0]
            target?.pixelFormat = .bgra8Unorm
            target?.isBlendingEnabled = true
            target?.sourceRGBBlendFactor = .one
            target?.sourceAlphaBlendFactor = .one
            // The shader says how much of the background it covers. A glow covers nothing and only adds light.
            target?.destinationRGBBlendFactor = .oneMinusSource1Alpha
            target?.destinationAlphaBlendFactor = .oneMinusSource1Alpha
            pipeline = try device.makeRenderPipelineState(descriptor: shape)
        } catch {
            assertionFailure("The sprite shader doesn't compile: \(error)")
            return nil
        }
        self.device = device
        self.queue = queue
        self.emptyTexture = emptyTexture
    }

    /// Shows a frame on a layer whose picture is `size` points large.
    func draw(_ frame: [SpriteBatch], on layer: CAMetalLayer, size: CGSize) {
        guard let drawable = layer.nextDrawable(), let commands = queue.makeCommandBuffer() else { return }
        encode(frame, to: drawable.texture, size: size, with: commands)
        commands.present(drawable)
        commands.commit()
    }

    /// Draws a frame to an image, for pictures without a screen.
    func image(of frame: [SpriteBatch], size: CGSize, scale: CGFloat) -> CGImage? {
        let (width, height) = (Int(size.width * scale), Int(size.height * scale))
        let shape = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: max(width, 1), height: max(height, 1), mipmapped: false)
        shape.usage = .renderTarget
        shape.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: shape), let commands = queue.makeCommandBuffer(),
            let context = CGContext.sprite(width: width, height: height), let data = context.data
        else { return nil }
        encode(frame, to: texture, size: size, with: commands)
        commands.commit()
        commands.waitUntilCompleted()
        texture.getBytes(
            data, bytesPerRow: context.bytesPerRow, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        return context.makeImage()
    }

    private func encode(
        _ frame: [SpriteBatch], to texture: any MTLTexture, size: CGSize, with commands: any MTLCommandBuffer
    ) {
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        pass.colorAttachments[0].storeAction = .store
        guard let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
        defer { encoder.endEncoding() }
        encoder.setRenderPipelineState(pipeline)
        for batch in frame {
            let length = batch.sprites.count * MemoryLayout<Sprite>.stride
            guard length > 0, let buffer = device.makeBuffer(bytes: batch.sprites, length: length) else { continue }
            // The size of the screen in points, pixels per point, and whether images keep hard pixels.
            var screen = SIMD4(
                Float(size.width), Float(size.height), Float(CGFloat(texture.width) / size.width),
                batch.sheet?.isPixelated == true ? 1 : 0)
            encoder.setVertexBuffer(buffer, offset: 0, index: 0)
            encoder.setVertexBytes(&screen, length: MemoryLayout.size(ofValue: screen), index: 1)
            encoder.setFragmentBytes(&screen, length: MemoryLayout.size(ofValue: screen), index: 1)
            encoder.setFragmentTexture(batch.sheet?.texture ?? emptyTexture, index: 0)
            encoder.drawPrimitives(
                type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: batch.sprites.count)
        }
    }
}
