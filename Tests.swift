import Foundation
import AppKit
import AVFoundation
@main struct Tests {
    static func main() throws {
        let res = URL(fileURLWithPath:CommandLine.arguments[1])
        let frames = res.appendingPathComponent("Frames")
        let files = try FileManager.default.contentsOfDirectory(at:frames,includingPropertiesForKeys:nil).filter { $0.pathExtension == "png" }
        precondition(files.count == 120)
        for url in files { precondition(NSBitmapImageRep(data:try! Data(contentsOf:url))?.pixelsWide == 256) }
        let names = Set(files.map { $0.deletingPathExtension().lastPathComponent })
        for x in 0...4 { for y in 0...6 { precondition(names.contains("face\(x)\(y)")) } }
        let audio = try AVAudioFile(forReading:res.appendingPathComponent("noot.wav"))
        precondition(audio.length == 20640 && audio.processingFormat.sampleRate == 24000)
        let buf = AVAudioPCMBuffer(pcmFormat:audio.processingFormat,frameCapacity:20640)!
        try audio.read(into:buf)
        let data = buf.floatChannelData![0]
        for start in [1440,12480] {
            let peak = (start..<(start+4800)).map { abs(data[$0]) }.max()!
            precondition(peak > 0.1 && peak < 1)
        }
        var p = PetState()
        let now = Date()
        func advance(_ t:Double) -> Bool { p.update(t,date:now.addingTimeInterval(t)) }
        func name(_ t:Double) -> String { p.frame(t,walking:false,looking:false) }
        for m in Mode.allCases {
            p.choose(m,0)
            for n in 0...80 { let t = Double(n)/40; _ = advance(t); precondition(names.contains(name(t))) }
            _ = advance(Double(m.minutes*60)); precondition(p.mode==nil)
        }
        p.choose(.work,0); _ = advance(3000); _ = advance(3599); precondition(p.rest == .awake)
        _ = advance(3600); precondition(name(3600)=="doze")
        _ = advance(7200); precondition(name(7200)=="bed00" && name(7204)=="bed16")
        p.tap(7205); precondition(p.rest == .awake)
        for i in 1...3 {
            p.wake(0); for _ in 0..<i { p.tap(1) }
            _ = advance(1.4); precondition(p.action==i && names.contains(name(1.4)))
        }
        p.sleep(.bed,5); precondition(name(5)=="bed00")
        p.alarm = now.addingTimeInterval(6)
        precondition(advance(6) && name(6).hasPrefix("honk"))
        precondition(!advance(6.4) && name(6.4).hasPrefix("dash"))
        precondition(advance(8)); p.wake(9); precondition(!p.ringing && p.alarm==nil)
        print("PASS: 120 frames, audio, gestures, timers, sleep and alarm")
    }
}
