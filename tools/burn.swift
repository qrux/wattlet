// make burn: load every CPU core and the GPU, to provoke Wattlet's overdrawn
// blink on a weak charger. Prints what Wattlet would see as it goes.
import Foundation
import Metal

@main
struct Burn {
    static func main() {
        let seconds = Double(CommandLine.arguments.dropFirst().first ?? "") ?? 60
        let end = Date().addingTimeInterval(seconds)

        let source = """
        #include <metal_stdlib>
        using namespace metal;
        kernel void burn(device float4 *data [[buffer(0)]], uint id [[thread_position_in_grid]]) {
            float4 a = data[id], b = a.yzwx + 1.0f;
            for (int i = 0; i < 512; i++) {
                a = fma(a, b, float4(0.5f));
                b = fma(b, float4(0.999f), fract(a));
                a = fract(a);
            }
            data[id] = a + b;
        }
        """
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue(),
              let library = try? device.makeLibrary(source: source, options: nil),
              let function = library.makeFunction(name: "burn"),
              let pipeline = try? device.makeComputePipelineState(function: function)
        else { print("burn: no usable GPU"); exit(1) }
        let count = 1 << 20
        guard let data = device.makeBuffer(length: count * 16, options: .storageModePrivate)
        else { print("burn: no GPU memory"); exit(1) }

        for _ in 0..<ProcessInfo.processInfo.activeProcessorCount {
            Thread.detachNewThread {
                var x = 1.0
                while Date() < end {
                    for _ in 0..<1_000_000 { x = (x * 1.0000001 + 0.5).truncatingRemainder(dividingBy: 1000) }
                }
                if x < 0 { print(x) }
            }
        }

        // A few command buffers in flight keeps the GPU from ever going idle.
        let slots = DispatchSemaphore(value: 3)
        Thread.detachNewThread {
            while Date() < end {
                slots.wait()
                guard let commands = queue.makeCommandBuffer(),
                      let encoder = commands.makeComputeCommandEncoder() else { break }
                encoder.setComputePipelineState(pipeline)
                encoder.setBuffer(data, offset: 0, index: 0)
                encoder.dispatchThreads(MTLSize(width: count, height: 1, depth: 1),
                                        threadsPerThreadgroup: MTLSize(width: pipeline.threadExecutionWidth, height: 1, depth: 1))
                encoder.endEncoding()
                commands.addCompletedHandler { _ in slots.signal() }
                commands.commit()
            }
        }

        print("burning for \(Int(seconds)) s, Ctrl-C to stop")
        while Date() < end {
            Thread.sleep(forTimeInterval: min(5, max(0, end.timeIntervalSinceNow)))
            let now = Power.current()
            print("wattlet sees: \(now.title)\(now.overdrawn ? "  OVERDRAWN, should be blinking" : "")")
        }
        print("done")
    }
}
