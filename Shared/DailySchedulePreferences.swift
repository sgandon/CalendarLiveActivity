import Foundation

struct DailySchedulePreferences {
    static let appGroupID = "group.com.macdeseb.CalendarLiveActivity"

    static let defaultStartHour = 7
    static let defaultStartMinute = 0

    private enum Key {
        static let startHour = "dailyStartHour"
        static let startMinute = "dailyStartMinute"
    }

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static var startHour: Int {
        get {
            if defaults.object(forKey: Key.startHour) == nil {
                return defaultStartHour
            }
            return defaults.integer(forKey: Key.startHour)
        }
        set {
            defaults.set(min(max(newValue, 0), 23), forKey: Key.startHour)
        }
    }

    static var startMinute: Int {
        get {
            if defaults.object(forKey: Key.startMinute) == nil {
                return defaultStartMinute
            }
            return defaults.integer(forKey: Key.startMinute)
        }
        set {
            defaults.set(min(max(newValue, 0), 59), forKey: Key.startMinute)
        }
    }

    static var startTimeDate: Date {
        get {
            Calendar.current.date(
                bySettingHour: startHour,
                minute: startMinute,
                second: 0,
                of: Date()
            ) ?? Date()
        }
        set {
            let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            startHour = components.hour ?? defaultStartHour
            startMinute = components.minute ?? defaultStartMinute
        }
    }

    static var formattedStartTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: startTimeDate)
    }
}
