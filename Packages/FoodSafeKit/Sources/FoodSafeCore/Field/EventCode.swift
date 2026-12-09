/// The closed list of event codes (B-26), in the order of the table of
/// `03-ENGINEERING/FIELD-QUALITY.md` §4. The case name is the code in lower
/// camel case, so `EventCode.allCases.map(\.rawValue)` equals the oracle list.
public enum EventCode: String, Sendable, CaseIterable {
    case appLaunch = "app.launch"
    case appMemory = "app.memory"
    case storeOpenFail = "store.open.fail"
    case storeSaveFail = "store.save.fail"
    case contentLoadFail = "content.load.fail"
    case starterApply = "starter.apply"
    case cookStart = "cook.start"
    case cookFinish = "cook.finish"
    case cookDiscard = "cook.discard"
    case timerStart = "timer.start"
    case timerExtend = "timer.extend"
    case timerFinish = "timer.finish"
    case alarmAuth = "alarm.auth"
    case alarmSchedule = "alarm.schedule"
    case alarmCancel = "alarm.cancel"
    case digestAuth = "digest.auth"
    case digestSchedule = "digest.schedule"
    case diagReceived = "diag.received"
    case reportOpen = "report.open"
    case reportMail = "report.mail"
    case stateInvalid = "state.invalid"
}
