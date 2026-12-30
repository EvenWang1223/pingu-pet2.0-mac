import Foundation

enum Mode: String, CaseIterable {
    case study = "Study", work = "Work", fit = "Fitness", follow = "Follow"
    var minutes: Int { self == .work ? 50 : self == .study ? 25 : 5 }
}
enum Rest { case awake, doze, bed }

struct PetState {
    var lastTouch = 0.0, start = 0.0, deadline = 0.0, bedAt = 0.0
    var mode: Mode?
    var rest = Rest.awake
    var alarm: Date?
    var ringAt: Double?
    var nextCall = 0.0, lastCall = 0.0
    var action = 0, clicks = 0
    var actionAt = 0.0, clickDue = 0.0, curiousUntil = 0.0, noticeUntil = 0.0
    var tired = false
    var ringing: Bool { ringAt != nil }

    mutating func touch(_ t: Double) { lastTouch = t }
    mutating func clearPose() {
        clicks = 0; action = 0; curiousUntil = 0; noticeUntil = 0
    }
    mutating func wake(_ t: Double) {
        touch(t); rest = .awake; ringAt = nil; clearPose()
    }
    mutating func choose(_ item: Mode?, _ t: Double) {
        wake(t); mode = item; start = t
        deadline = t + Double((item?.minutes ?? 0) * 60)
    }
    mutating func sleep(_ kind: Rest, _ t: Double) {
        wake(t); rest = kind; bedAt = t
    }
    mutating func tap(_ t: Double) {
        touch(t)
        if ringing || rest != .awake { wake(t); return }
        clicks += 1; clickDue = t + (clicks == 3 ? 0 : 0.32)
        if clicks == 3 { beginAction(t) }
    }
    mutating func beginAction(_ t: Double) {
        action = clicks; clicks = 0; actionAt = t; curiousUntil = 0
    }
    mutating func update(_ t: Double, date: Date) -> Bool {
        if let current = mode, t >= deadline {
            tired = current == .follow; noticeUntil = t + 5.5; mode = nil
        }
        if let due = alarm, date >= due {
            alarm = nil; clearPose(); rest = .awake; ringAt = t; nextCall = t
        }
        if ringing {
            if t >= nextCall { lastCall = t; nextCall = t + 2; return true }
            return false
        }
        if t - lastTouch >= 7200 && rest != .bed {
            clearPose(); rest = .bed; bedAt = t
        } else if t - lastTouch >= 3600 && rest == .awake {
            clearPose(); rest = .doze
        }
        if clicks > 0 && t >= clickDue { beginAction(t) }
        if action != 0 && t - actionAt >= 1.8 { action = 0 }
        return false
    }
    func frame(_ t: Double, walking: Bool, looking: Bool) -> String {
        if let origin = ringAt {
            let dt = t - lastCall
            let horn = dt < 0.31 || (dt >= 0.48 && dt < 0.81)
            return (horn ? "honk" : "dash") + String(Int((t-origin)/0.057)%8)
        }
        if rest == .doze { return "doze" }
        if rest == .bed {
            let dt = t-bedAt
            let n: Int
            if dt < 0.63 { n = Int(dt/0.09) }
            else if dt < 3.33 { n = 7 + Int((dt-0.63)/0.45) }
            else { n = min(16,13 + Int((dt-3.33)/0.15)) }
            return String(format:"bed%02d",n)
        }
        if action != 0 {
            let dt = t - actionAt
            let i = Int(dt / 0.085) % 10
            let k = action == 2 ? max(0,min(4,Int(min(dt,1.8-dt)/0.095))) : min(i,9-i)
            return ["","wave","kiss","both"][action] + String(k+1)
        }
        if walking { return "walk" + String(Int(t/0.095)%8) }
        switch mode {
        case .study: return "study" + String(Int((t-start)/0.1)%8)
        case .work: return "work" + String(Int((t-start)/0.075)%8)
        case .fit:
            let k = Int((t-start)/0.115)%14
            return "fit" + String(min(k,14-k))
        default:
            if tired && t < noticeUntil { return "sleep" }
            if looking { return "resting" }
            return Int(t*1000)%4030 < 150 ? "blink" : "idle"
        }
    }
}
