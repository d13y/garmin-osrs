/*
 * Special event definitions and event selection rules.
 *
 * Add or edit event dictionaries in getMoonEvents() and
 * getZodiacEvents(). The selection helpers below interpret the date and
 * time fields and choose the active event with the lowest priority
 * number. If priorities tie, the first matching item in the list wins.
 *
 * A null year means the date recurs every year; null time fields mean
 * the event applies all day. Keep event matching here so Astrology.mc
 * can focus on how selected events affect the displayed symbols.
 */

using Toybox.Time;
using Toybox.Time.Gregorian;

class SpecialEvents {

    // Event dictionaries share one schema. Date fields are inclusive;
    // a null year makes the month/day recur annually, and null time
    // fields make the event all-day. Lower priority numbers win.
    static function getMoonEvents() {

        return [
            {
                :priority => 1,

                :startYear => 2027,
                :startMonth => 2,
                :startDay => 20,

                :endYear => 2027,
                :endMonth => 2,
                :endDay => 21,

                :startHour => null,
                :startMinute => null,

                :endHour => null,
                :endMinute => null,

                :resource => Rez.Drawables.eclipseLunar
            },

            {
                :priority => 2,

                :startYear => 2026,
                :startMonth => 8,
                :startDay => 12,

                :endYear => 2026,
                :endMonth => 8,
                :endDay => 12,

                :startHour => 18,
                :startMinute => 0,

                :endHour => 20,
                :endMinute => 0,

                :resource => Rez.Drawables.eclipseSolar
            }
        ];
    }


    // Birthday/anniversary-style events replace the zodiac icon only;
    // moon events are configured separately above.
    static function getZodiacEvents() {

        return [
            {
                :priority => 1,

                :startYear => null,
                :startMonth => 2,
                :startDay => 22,

                :endYear => null,
                :endMonth => 2,
                :endDay => 22,

                :startHour => null,
                :startMinute => null,

                :endHour => null,
                :endMinute => null,

                :resource => Rez.Drawables.birthday
            }
        ];
    }


    // --------------------------------------------------------
    // Event date and time matching
    // --------------------------------------------------------

    static function isLeapYear(year) {

        var yearNumber = year.toNumber();

        return (yearNumber % 4 == 0 &&
                yearNumber % 100 != 0) ||
            (yearNumber % 400 == 0);
    }


    static function getDayOfYear(month, day, year) {

        var monthNumber = month.toNumber();
        var dayNumber = day.toNumber();
        var yearNumber = year.toNumber();

        var daysBeforeMonth = [
            0,    // January
            31,   // February
            59,   // March
            90,   // April
            120,  // May
            151,  // June
            181,  // July
            212,  // August
            243,  // September
            273,  // October
            304,  // November
            334   // December
        ];

        var dayOfYear =
            daysBeforeMonth[monthNumber - 1] +
            dayNumber;

        if (monthNumber > 2 &&
            SpecialEvents.isLeapYear(yearNumber)) {

            dayOfYear++;
        }

        return dayOfYear;
    }


    // Supports fixed-year events and annual recurring ranges, including
    // ranges that cross 31 December into the next calendar year.
    static function isEventDateActive(event, nowInfo) {

        // Events without date constraints are always active.
        if (event[:startMonth] == null &&
            event[:startDay] == null &&
            event[:endMonth] == null &&
            event[:endDay] == null) {

            return true;
        }

        // Events with a year are limited to the specified dates.
        if (event[:startYear] != null ||
            event[:endYear] != null) {

            var nowYear = nowInfo.year.toNumber();
            var nowMonth = nowInfo.month.toNumber();
            var nowDay = nowInfo.day.toNumber();

            var startDate =
                event[:startYear] * 10000 +
                event[:startMonth] * 100 +
                event[:startDay];

            var endDate =
                event[:endYear] * 10000 +
                event[:endMonth] * 100 +
                event[:endDay];

            var nowDate =
                nowYear * 10000 +
                nowMonth * 100 +
                nowDay;

            return nowDate >= startDate &&
                nowDate <= endDate;
        }

        // Otherwise, compare recurring annual dates by day of year.
        var nowDayOfYear = SpecialEvents.getDayOfYear(
            nowInfo.month,
            nowInfo.day,
            nowInfo.year
        );

        var startDayOfYear = SpecialEvents.getDayOfYear(
            event[:startMonth],
            event[:startDay],
            nowInfo.year
        );

        var endDayOfYear = SpecialEvents.getDayOfYear(
            event[:endMonth],
            event[:endDay],
            nowInfo.year
        );

        if (startDayOfYear <= endDayOfYear) {
            return nowDayOfYear >= startDayOfYear &&
                nowDayOfYear <= endDayOfYear;
        }

        // Recurring range crosses New Year.
        return nowDayOfYear >= startDayOfYear ||
            nowDayOfYear <= endDayOfYear;
    }


    // Times are local watch time. Missing time fields mean all day;
    // a start later than the end represents a window crossing midnight.
    static function isEventTimeActive(event, nowInfo) {

        // Missing time fields mean the event lasts all day.
        if (event[:startHour] == null ||
            event[:startMinute] == null ||
            event[:endHour] == null ||
            event[:endMinute] == null) {

            return true;
        }

        var nowMinutes =
            nowInfo.hour * 60 +
            nowInfo.min;

        var startMinutes =
            event[:startHour] * 60 +
            event[:startMinute];

        var endMinutes =
            event[:endHour] * 60 +
            event[:endMinute];

        if (startMinutes <= endMinutes) {
            return nowMinutes >= startMinutes &&
                nowMinutes <= endMinutes;
        }

        // Time range crosses midnight.
        return nowMinutes >= startMinutes ||
            nowMinutes <= endMinutes;
    }


    static function isEventActive(event, nowInfo) {

        if (!SpecialEvents.isEventDateActive(event, nowInfo)) {
            return false;
        }

        return SpecialEvents.isEventTimeActive(event, nowInfo);
    }


    // Lower priority numbers take precedence. If priorities tie,
    // retain the first matching event in the configured list.
    // Stable tie behaviour is intentional: when priorities are equal,
    // the first active event in the configured list remains selected.
    static function getHighestPriorityEvent(events, nowInfo) {

        var selectedEvent = null;
        var selectedPriority = null;

        for (var i = 0; i < events.size(); i += 1) {

            var event = events[i];

            if (!SpecialEvents.isEventActive(event, nowInfo)) {
                continue;
            }

            var priority = event[:priority];

            if (selectedEvent == null ||
                priority < selectedPriority) {

                selectedEvent = event;
                selectedPriority = priority;
            }
        }

        return selectedEvent;
    }


    // Return the highest-priority event active at the current time.
    static function getActiveEvent(events) {

        var nowInfo = Gregorian.info(
            Time.now(),
            Time.FORMAT_SHORT
        );

        return SpecialEvents.getHighestPriorityEvent(
            events,
            nowInfo
        );
    }

}