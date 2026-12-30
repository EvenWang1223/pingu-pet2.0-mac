import AppKit
import AVFoundation

// All AppKit coordinates are in points, with a lower-left origin.
let epoch = Date()
func seconds() -> Double { max(0,Date().timeIntervalSince(epoch)) }
func boundsFor(_ p: NSPoint) -> NSRect {
    (NSScreen.screens.first { $0.frame.contains(p) } ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame
}
func timeLabel(_ date: Date) -> String {
    let fmt = DateFormatter(); fmt.dateFormat = "HH:mm"; return fmt.string(from:date)
}
func limit(_ n: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat { min(max(n,lo),hi) }
final class Canvas: NSView {
    weak var pet: Desktop?
    override func acceptsFirstMouse(for event:NSEvent?) -> Bool { true }
    override func draw(_ dirtyRect:NSRect) {
        NSColor.clear.setFill(); bounds.fill(using:.copy); pet?.draw()
    }
    override func rightMouseDown(with event:NSEvent) { pet?.showMenu(event) }
    override func mouseDown(with event:NSEvent) {
        guard let p = pet else {return}
        if event.modifierFlags.contains(.control) {p.showMenu(event);return}
        if p.state.ringing || p.state.rest != .awake { p.wake();return }
        p.state.touch(seconds())
        if p.badge.contains(convert(event.locationInWindow,from:nil)), p.state.mode != nil {
            p.state.choose(nil,seconds()); return
        }
        p.anchor = NSEvent.mouseLocation; p.origin = p.center; p.dragged = false
    }
    override func mouseDragged(with event:NSEvent) {
        guard let p = pet, let start = p.anchor else {return}
        let mouse = NSEvent.mouseLocation
        let dx = mouse.x-start.x, dy = mouse.y-start.y
        if hypot(dx,dy)>4 {p.dragged = true}
        if p.dragged {
            p.state.clearPose(); p.state.touch(seconds())
            p.center = NSPoint(x:p.origin.x+dx,y:p.origin.y+dy); p.place()
        }
    }
    override func mouseUp(with event:NSEvent) {
        guard let p = pet,p.anchor != nil else {return}
        p.anchor = nil
        if !p.dragged { p.state.tap(seconds()) } else { p.state.touch(seconds()) }
    }
}

final class Desktop: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let canvas = Canvas(frame:NSRect(x:0,y:0,width:280,height:308))
    var panel: NSPanel!
    var status: NSStatusItem!
    var timer: Timer?
    var player: AVAudioPlayer?
    var soundError = false
    var state = PetState()
    var center = NSPoint.zero, origin = NSPoint.zero, home = NSPoint.zero
    var anchor: NSPoint?
    var dragged = false, walking = false, left = false, inMenu = false, editing = false
    var velocity = NSPoint(x:26,y:13)
    var images = [String:NSImage](), masks = [String:NSBitmapImageRep]()
    var body = "idle", face: String?, faceLeft = false, headX: CGFloat = 0
    var bodyRect = NSRect(x:12,y:38,width:256,height:256)
    let badge = NSRect(x:33,y:8,width:214,height:32)
    var caption = "", zOffset = 0
    var peek = 0
    var lastPaint = ""
    var resources: URL { Bundle.main.resourceURL! }

    func applicationDidFinishLaunching(_ notification:Notification) {
        do {
            let urls = try FileManager.default.contentsOfDirectory(at:resources.appendingPathComponent("Frames"), includingPropertiesForKeys:nil)
            for url in urls where url.pathExtension == "png" {
                let key = url.deletingPathExtension().lastPathComponent
                let data = try Data(contentsOf:url)
                images[key] = NSImage(data:data); masks[key] = NSBitmapImageRep(data:data)
            }
            guard images.count == 120 else { throw CocoaError(.fileReadCorruptFile) }
        } catch {
            NSAlert(error:error).runModal(); NSApp.terminate(nil);return
        }
        panel = NSPanel(contentRect:canvas.bounds,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false
        panel.level = .floating; panel.hidesOnDeactivate = false; panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        panel.contentView = canvas; canvas.pet = self
        status = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        status.button?.title = "🐧"; status.button?.toolTip = "Pingu Desktop"
        let menu = NSMenu(); menu.delegate = self; menuNeedsUpdate(menu); status.menu = menu
        recenter(); panel.orderFrontRegardless()
        state.touch(seconds()); tick()
        if CommandLine.arguments.contains("--smoke-test") {
            let menu = NSMenu()
            menuNeedsUpdate(menu)
            precondition(menu.items.count >= 10 && panel.isVisible)
            precondition(images["idle"] != nil && masks.count == 120)
            for m in Mode.allCases {
                state.choose(m,seconds()); tick(); canvas.display()
                precondition(images[body] != nil)
            }
            state.choose(nil,seconds())
            for kind in [Rest.doze,.bed] {
                state.sleep(kind,seconds()); tick(); canvas.display()
                precondition(images[body] != nil)
            }
            wake()
            print("PASS: AppKit panel, menu, four modes, sleep and wake")
            NSApp.terminate(nil);return
        }
        let t = Timer(timeInterval:0.04,repeats:true) { [weak self] _ in self?.tick() }
        timer = t; RunLoop.main.add(t,forMode:.common)
    }
    func applicationDidChangeScreenParameters(_ notification:Notification) {
        if panel != nil && !NSScreen.screens.contains(where:{$0.frame.contains(center)}) {recenter()}
    }
    func recenter() {
        let r = boundsFor(NSEvent.mouseLocation)
        center = NSPoint(x:r.maxX-175,y:r.minY+175); place()
    }
    func place() {panel.setFrameOrigin(NSPoint(x:round(center.x-140),y:round(center.y-166)))}
    func wake() {
        if state.ringing {center = home;place()}
        player?.stop(); state.wake(seconds()); peek = 0; walking = false
    }
    @objc func play() {
        do {
            if player == nil {player = try AVAudioPlayer(contentsOf:resources.appendingPathComponent("noot.wav"))}
            player?.stop(); player?.currentTime = 0
            soundError = player?.play() != true
        } catch { soundError = true }
        if soundError && !state.ringing {NSSound.beep()}
    }
    func menuNeedsUpdate(_ menu:NSMenu) {
        menu.removeAllItems()
        func add(_ title:String,_ tag:Int,_ parent:NSMenu) {
            let item = parent.addItem(withTitle:title,action:#selector(selectItem(_:)),keyEquivalent:"")
            item.target = self; item.tag = tag
        }
        if state.ringing || state.rest != .awake {add(state.ringing ? "Stop alarm" : "Wake up",10,menu)}
        for (i,m) in Mode.allCases.enumerated() {
            add(m.rawValue+"  ·  "+String(m.minutes)+" min",i,menu)
            if state.mode == m {menu.items.last?.state = .on}
        }
        menu.addItem(.separator())
        let sleep = NSMenu(title:"Sleep")
        add("Doze",4,sleep);add("Go to bed",5,sleep)
        menu.addItem(withTitle:"Sleep",action:nil,keyEquivalent:"").submenu = sleep
        let alarm = NSMenu(title:"Alarm")
        add("Set time…",6,alarm);add("Test sound",7,alarm)
        if state.alarm != nil {add("Off",8,alarm)}
        menu.addItem(withTitle:"Alarm"+(state.alarm.map{"  "+timeLabel($0)} ?? ""),action:nil,keyEquivalent:"").submenu = alarm
        menu.addItem(.separator())
        add("Stop",9,menu); add("Bring Pingu here",11,menu); add("Quit Pingu",12,menu)
    }
    func menuWillOpen(_ menu:NSMenu) { inMenu = true; state.touch(seconds()) }
    func menuDidClose(_ menu:NSMenu) { inMenu = false; state.touch(seconds()) }
    func showMenu(_ event:NSEvent) {
        if state.ringing {wake();return}
        let m = NSMenu(); m.delegate = self; menuNeedsUpdate(m)
        NSMenu.popUpContextMenu(m,with:event,for:canvas)
    }
    @objc func selectItem(_ item:NSMenuItem) {
        let t = seconds(); state.touch(t)
        if state.ringing {wake()}
        switch item.tag {
        case 0...3: state.choose(Mode.allCases[item.tag],t)
        case 4,5: state.sleep(item.tag == 4 ? .doze : .bed,t)
        case 6: DispatchQueue.main.async { self.setAlarm() }
        case 7: play()
        case 8: state.alarm = nil
        case 9: state.choose(nil,t)
        case 10: wake()
        case 11: recenter()
        case 12: NSApp.terminate(nil)
        default: break
        }
    }
    func setAlarm() {
        editing = true
        defer {editing = false;state.touch(seconds())}
        let a = NSAlert(); a.messageText = "Alarm"
        a.informativeText = "Local time · "+timeLabel(Date())+"   /   Rings once at the next occurrence."
        let picker = NSDatePicker(frame:NSRect(x:0,y:0,width:210,height:30))
        picker.datePickerStyle = .textFieldAndStepper; picker.datePickerElements = [.hourMinute]
        picker.dateValue = state.alarm ?? Date().addingTimeInterval(60)
        a.accessoryView = picker; a.addButton(withTitle:"Set"); a.addButton(withTitle:"Cancel")
        NSApp.activate(ignoringOtherApps:true)
        if a.runModal() == .alertFirstButtonReturn {
            let cal = Calendar.autoupdatingCurrent
            var match = cal.dateComponents([.hour,.minute],from:picker.dateValue)
            match.second = 0
            state.alarm = cal.nextDate(after:Date(),matching:match,matchingPolicy:.nextTime)
        }
    }
    func move(_ mouse:NSPoint, _ t:Double) {
        walking = false
        if state.ringing {
            let r = boundsFor(home).insetBy(dx:122,dy:161)
            center.x += velocity.x;center.y += velocity.y
            if center.x <= r.minX || center.x >= r.maxX {velocity.x.negate()}
            if center.y <= r.minY || center.y >= r.maxY {velocity.y.negate()}
            center.x = limit(center.x,r.minX,r.maxX);center.y = limit(center.y,r.minY,r.maxY)
            left = velocity.x < 0;place()
        } else if state.mode == .follow && state.rest == .awake && state.action == 0 && state.clicks == 0 && anchor == nil && !inMenu && !editing {
            let x = mouse.x-center.x, y = mouse.y-center.y, d = hypot(x,y)
            if d > 91 {
                let step = limit((d-78)/5,3,15)/d
                let old = center
                center.x += x*step;center.y += y*step
                if let screen = NSScreen.screens.first(where:{$0.frame.contains(mouse) && $0.frame.contains(center)}) {
                    let r = screen.visibleFrame
                    center.x = limit(center.x,r.minX+88,r.maxX-88)
                    center.y = limit(center.y,r.minY+160,r.maxY-103)
                }
                walking = center != old
                if abs(x)>1 {left = x<0};place()
            }
        }
    }
    func tick() {
        let t = seconds(), mouse = NSEvent.mouseLocation
        if anchor != nil || editing || inMenu {state.touch(t)}
        let alreadyRunning = state.ringing
        if state.update(t,date:Date()) {
            if !alreadyRunning {home = center; anchor = nil; velocity = NSPoint(x:26,y:13)}
            play()
        }
        if state.ringing && CGEventSource.keyState(.combinedSessionState,key:53) {wake()}
        move(mouse,t)
        let eligible = !state.ringing && state.rest == .awake && state.action == 0 && !inMenu && !editing && anchor == nil
        // Only the time since a key press is used. No event taps or character capture.
        if eligible && CGEventSource.secondsSinceLastEventType(.combinedSessionState,eventType:.keyDown) < 0.08 &&
            NSEvent.modifierFlags.intersection([.command,.option,.control]).isEmpty {
            state.curiousUntil = t + 1.35
        }
        peek = eligible ? min(5,max(0,peek+(t < state.curiousUntil ? 1 : -1))) : 0
        body = state.frame(t,walking:walking,looking:peek>0)
        face = nil;headX = 0
        if walking || body=="resting" || body.hasPrefix("study") || body.hasPrefix("work") || body.hasPrefix("fit") {
            let dx = mouse.x-center.x, dy = center.y+61-mouse.y
            let d = max(24,hypot(dx,dy))
            let yaw = walking ? (left ? -4 : 4) : 0
            let pitch = state.mode == .study || state.mode == .work ? 2 : 0
            let horizontal = (yaw*(5-peek)+Int((4*dx/d).rounded())*peek)/5
            let vertical = (pitch*(5-peek)+Int((3*dy/d).rounded())*peek)/5
            face = "face"+String(abs(horizontal))+String(vertical+3)
            faceLeft = horizontal<0; if walking {headX = left ? -11 : 11}
        }
        caption = "";zOffset = 0
        if state.ringing { caption = soundError ? "Audio error · Click to stop" : "NOOT! NOOT!   [Esc]" }
        else if state.rest != .awake {
            if state.rest == .doze || body=="bed16" {zOffset = Int(t*10)%14+1}
        } else if let m = state.mode {
            let s = max(0,Int(ceil(state.deadline-t)))
            caption = m.rawValue+String(format:"   %02d:%02d",s/60,s%60)
        } else if t<state.noticeUntil {caption = state.tired ? "I'm tired! Time to rest." : "Done! Take a break."}
        let key = [body,face ?? "",String(faceLeft),String(left),caption,String(zOffset)].joined(separator:"/")
        if key != lastPaint {canvas.needsDisplay = true; lastPaint = key}
        let point = panel.convertPoint(fromScreen:mouse)
        if anchor == nil {
            let hit = (!caption.isEmpty && badge.contains(point)) || opaque(body,bodyRect,mirrored,point) ||
                (face.map {opaque($0,bodyRect.offsetBy(dx:headX,dy:0),faceLeft,point)} ?? false)
            if panel.ignoresMouseEvents == hit {panel.ignoresMouseEvents = !hit}
        }
    }
    var mirrored: Bool {left && (walking || state.ringing)}
    func opaque(_ key:String,_ rect:NSRect,_ flip:Bool,_ p:NSPoint) -> Bool {
        guard rect.contains(p),let rep = masks[key] else {return false}
        let x = Int(p.x-rect.minX), y = 255-Int(p.y-rect.minY)
        return (rep.colorAt(x:flip ? 255-x : x,y:y)?.alphaComponent ?? 0)>0.04
    }
    func layer(_ key:String,_ rect:NSRect,_ flip:Bool) {
        NSGraphicsContext.saveGraphicsState()
        if flip {
            let a = NSAffineTransform();a.translateX(by:rect.midX*2,yBy:0);a.scaleX(by:-1,yBy:1);a.concat()
        }
        images[key]?.draw(in:rect,from:.zero,operation:.sourceOver,fraction:1)
        NSGraphicsContext.restoreGraphicsState()
    }
    func draw() {
        layer(body,bodyRect,mirrored)
        if let f = face {layer(f,bodyRect.offsetBy(dx:headX,dy:0),faceLeft)}
        if zOffset>0 {
            for i in 0...2 {
                let attrs:[NSAttributedString.Key:Any] = [.font:NSFont.systemFont(ofSize:CGFloat(14+i*4),weight:.heavy),.foregroundColor:NSColor.systemBlue]
                ("Z" as NSString).draw(at:NSPoint(x:CGFloat(158+i*19),y:CGFloat(230+i*18+zOffset)),withAttributes:attrs)
            }
        }
        if !caption.isEmpty {
            NSColor(srgbRed:0.12,green:0.2,blue:0.29,alpha:0.97).setFill()
            NSBezierPath(roundedRect:badge,xRadius:16,yRadius:16).fill()
            let attrs:[NSAttributedString.Key:Any] = [.font:NSFont.monospacedDigitSystemFont(ofSize:14,weight:.semibold),.foregroundColor:NSColor.white]
            let size = (caption as NSString).size(withAttributes:attrs)
            (caption as NSString).draw(at:NSPoint(x:badge.midX-size.width/2,y:badge.midY-size.height/2),withAttributes:attrs)
        }
    }
}
let app = NSApplication.shared
let desktop = Desktop()
app.setActivationPolicy(.accessory)
app.delegate = desktop
app.run()
