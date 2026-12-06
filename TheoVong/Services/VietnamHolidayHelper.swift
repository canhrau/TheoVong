import Foundation

struct HolidayItem: Identifiable, Equatable {
    let id: String
    let title: String
    let isPublicHoliday: Bool // Ngày nghỉ lễ chính thức
}

enum VietnamHolidayHelper {
    /// Returns Vietnamese solar & lunar holidays for a given Gregorian date.
    static func holidays(on date: Date, calendar: Calendar = .current) -> [HolidayItem] {
        var result: [HolidayItem] = []
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)

        // 1. Solar holidays (Dương lịch)
        switch (month, day) {
        case (1, 1):
            result.append(HolidayItem(id: "solar_1_1", title: "Tết Dương lịch (Nghỉ lễ)", isPublicHoliday: true))
        case (2, 14):
            result.append(HolidayItem(id: "solar_2_14", title: "Lễ Tình nhân (Valentine)", isPublicHoliday: false))
        case (3, 8):
            result.append(HolidayItem(id: "solar_3_8", title: "Quốc tế Phụ nữ 8/3", isPublicHoliday: false))
        case (4, 30):
            result.append(HolidayItem(id: "solar_4_30", title: "Giải phóng miền Nam 30/4 (Nghỉ lễ)", isPublicHoliday: true))
        case (5, 1):
            result.append(HolidayItem(id: "solar_5_1", title: "Quốc tế Lao động 1/5 (Nghỉ lễ)", isPublicHoliday: true))
        case (6, 1):
            result.append(HolidayItem(id: "solar_6_1", title: "Quốc tế Thiếu nhi 1/6", isPublicHoliday: false))
        case (9, 2):
            result.append(HolidayItem(id: "solar_9_2", title: "Quốc khánh 2/9 (Nghỉ lễ)", isPublicHoliday: true))
        case (10, 20):
            result.append(HolidayItem(id: "solar_10_20", title: "Ngày Phụ nữ Việt Nam 20/10", isPublicHoliday: false))
        case (11, 20):
            result.append(HolidayItem(id: "solar_11_20", title: "Ngày Nhà giáo Việt Nam 20/11", isPublicHoliday: false))
        case (12, 24):
            result.append(HolidayItem(id: "solar_12_24", title: "Đêm Giáng sinh", isPublicHoliday: false))
        case (12, 25):
            result.append(HolidayItem(id: "solar_12_25", title: "Lễ Giáng sinh (Noel)", isPublicHoliday: false))
        default:
            break
        }

        // 2. Lunar holidays (Âm lịch) using built-in Lunar calendar
        var lunarCal = Calendar(identifier: .chinese)
        lunarCal.timeZone = calendar.timeZone
        let lunarComps = lunarCal.dateComponents([.month, .day, .isLeapMonth], from: date)
        if lunarComps.isLeapMonth != true, let lMonth = lunarComps.month, let lDay = lunarComps.day {
            switch (lMonth, lDay) {
            case (1, 1):
                result.append(HolidayItem(id: "lunar_1_1", title: "Mùng 1 Tết Nguyên Đán (Nghỉ lễ)", isPublicHoliday: true))
            case (1, 2):
                result.append(HolidayItem(id: "lunar_1_2", title: "Mùng 2 Tết Nguyên Đán (Nghỉ lễ)", isPublicHoliday: true))
            case (1, 3):
                result.append(HolidayItem(id: "lunar_1_3", title: "Mùng 3 Tết Nguyên Đán (Nghỉ lễ)", isPublicHoliday: true))
            case (1, 15):
                result.append(HolidayItem(id: "lunar_1_15", title: "Rằm tháng Giêng (Tết Nguyên Tiêu)", isPublicHoliday: false))
            case (3, 10):
                result.append(HolidayItem(id: "lunar_3_10", title: "Giỗ Tổ Hùng Vương 10/3 ÂL (Nghỉ lễ)", isPublicHoliday: true))
            case (5, 5):
                result.append(HolidayItem(id: "lunar_5_5", title: "Tết Đoan Ngọ 5/5 ÂL", isPublicHoliday: false))
            case (7, 15):
                result.append(HolidayItem(id: "lunar_7_15", title: "Lễ Vu Lan (Rằm tháng 7)", isPublicHoliday: false))
            case (8, 15):
                result.append(HolidayItem(id: "lunar_8_15", title: "Tết Trung Thu 15/8 ÂL", isPublicHoliday: false))
            case (12, 23):
                result.append(HolidayItem(id: "lunar_12_23", title: "Ông Công Ông Táo 23 tháng Chạp", isPublicHoliday: false))
            default:
                break
            }
        }

        return result
    }

    static func holidaysInMonth(year: Int, month: Int, calendar: Calendar = .current) -> [(Date, HolidayItem)] {
        guard let start = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
              let range = calendar.range(of: .day, in: .month, for: start) else { return [] }
        var out: [(Date, HolidayItem)] = []
        for d in range {
            if let date = calendar.date(from: DateComponents(year: year, month: month, day: d)) {
                for h in holidays(on: date, calendar: calendar) {
                    out.append((date, h))
                }
            }
        }
        return out
    }
}
