import AVFoundation

final class Board: @unchecked Sendable {
  let ptr: OpaquePointer
  init() throws {
    guard let p = boardNew() else { throw Problem.unavailable }
    ptr = p
    for (i, s) in sounds.enumerated() {
      let a = try AVAudioFile(forReading: assets.appendingPathComponent(s.file + ".wav"))
      let f = a.processingFormat
      guard
        f.sampleRate == 24000 && f.channelCount == 2 && !f.isInterleaved && a.length >= 24000
          && a.length <= 2_880_000,
        let data = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: AVAudioFrameCount(a.length))
      else { throw Problem.format }
      try a.read(into: data)
      guard let planes = data.floatChannelData, Int(data.frameLength) == a.length,
        boardSet(p, Int32(i), planes[0], planes[1], data.frameLength) == 1
      else { throw Problem.format }
    }
  }
  deinit { boardFree(ptr) }
  func set(_ levels: [Double], ramp: Float) {
    for (i, v) in levels.enumerated() { boardGain(ptr, Int32(i), Float(v), ramp) }
  }
  func master(_ volume: Double, ramp: Float) { boardGain(ptr, 12, Float(volume), ramp) }
}
final class Deck {
  let board: Board
  let engine = AVAudioEngine()
  let source: AVAudioSourceNode
  let format = AVAudioFormat(standardFormatWithSampleRate: 24000, channels: 2)!
  init(offline: Bool = false, muted: Bool = false) throws {
    let b = try Board()
    board = b
    source = AVAudioSourceNode(format: format) { _, _, n, buffers in
      let status = boardRender(b.ptr, n, buffers)
      if muted {
        for plane in UnsafeMutableAudioBufferListPointer(buffers) {
          if let ptr = plane.mData { memset(ptr, 0, Int(plane.mDataByteSize)) }
        }
      }
      return status
    }
    engine.attach(source)
    try engine.connectNode(source, to: engine.mainMixerNode, format: format)
    if muted { engine.mainMixerNode.outputVolume = 0 }
    if offline {
      try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
    }
  }
  func start() throws {
    if !engine.isRunning {
      engine.prepare()
      try engine.start()
    }
  }
  deinit { engine.stop() }
}
