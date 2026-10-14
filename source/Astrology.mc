/*
 * Moon and zodiac display logic.
 *
 * This class calculates the current moon phase and Western zodiac sign,
 * then chooses which drawable (if any) should be shown. Weather
 * conditions are supplied by WatchFaceView because sunrise/sunset and
 * day/night decisions depend on the observation location.
 *
 * Special event definitions and date/time matching live in
 * SpecialEvents.mc. This class decides how those results interact with
 * sunrise/sunset, the normal moon phase, and the normal zodiac sign.
 */

using Toybox.Time;
using Toybox.Time.Gregorian;

class Astrology {

    // --------------------------------------------------------
    // Moon
    // --------------------------------------------------------

    // Average synodic month in days. This gives a lightweight phase
    // estimate without requiring an online astronomy service.
    const MOON_CYCLE = 29.53059;

    // Known new-moon timestamp used as the phase-cycle anchor:
    // 21 September 2025, 19:54 UTC. If changing this anchor, keep it
    // as a Unix timestamp in seconds and verify phase boundaries.
    const REFERENCE_NEW_MOON = 1758484440;

    const MOON_NEW = 0;
    const MOON_WAXING_CRESCENT = 1;
    const MOON_FIRST_QUARTER = 2;
    const MOON_WAXING_GIBBOUS = 3;
    const MOON_FULL = 4;
    const MOON_WANING_GIBBOUS = 5;
    const MOON_LAST_QUARTER = 6;
    const MOON_WANING_CRESCENT = 7;


    // --------------------------------------------------------
    // Zodiac
    // --------------------------------------------------------

    const ZODIAC_ARIES = 0;
    const ZODIAC_TAURUS = 1;
    const ZODIAC_GEMINI = 2;
    const ZODIAC_CANCER = 3;
    const ZODIAC_LEO = 4;
    const ZODIAC_VIRGO = 5;
    const ZODIAC_LIBRA = 6;
    const ZODIAC_SCORPIO = 7;
    const ZODIAC_SAGITTARIUS = 8;
    const ZODIAC_CAPRICORN = 9;
    const ZODIAC_AQUARIUS = 10;
    const ZODIAC_PISCES = 11;


    // --------------------------------------------------------
    // SUN MODIFIERS
    // --------------------------------------------------------

    const SUN_EVENT_NONE = 0;
    const SUN_EVENT_SUNRISE = 1;
    const SUN_EVENT_SUNSET = 2;


    // --------------------------------------------------------
    // Current state
    // --------------------------------------------------------

    var moonPhase = MOON_NEW;
    var zodiacSign = ZODIAC_ARIES;

    // Stores the full calendar date used for the last zodiac
    // calculation, rather than only the day number.
    var lastZodiacDate = null;

    var weatherConditions = null;


    // --------------------------------------------------------
    // Initialisation
    // --------------------------------------------------------

    function initialize() {
        update();
    }

    // Called by WatchFaceView each update. Passing conditions in keeps
    // location-dependent sun calculations in sync with the weather API.
    function setWeatherConditions(conditions) {
        weatherConditions = conditions;
        update();
    }


    // --------------------------------------------------------
    // Day / night
    // --------------------------------------------------------
    //
    // Returns:
    //   true  = night
    //   false = daytime
    //   null  = cannot determine day/night
    //
    // A null result is deliberately NOT treated as daytime.
    // This prevents missing location/sunrise/sunset information
    // from causing the moon logic to make the wrong decision.
    // --------------------------------------------------------

    function isNight() {

        if (weatherConditions == null) {
            return null;
        }

        var location =
            weatherConditions.observationLocationPosition;

        if (location == null) {
            return null;
        }

        var date = Time.now();

        var sunrise = Weather.getSunrise(
            location,
            date
        );

        var sunset = Weather.getSunset(
            location,
            date
        );

        if (sunrise == null || sunset == null) {
            return null;
        }

        var sunriseLocal = Gregorian.localMoment(
            location,
            sunrise
        );

        var sunsetLocal = Gregorian.localMoment(
            location,
            sunset
        );

        if (sunriseLocal == null || sunsetLocal == null) {
            return null;
        }

        var nowInfo = Gregorian.info(
            date,
            Time.FORMAT_LONG
        );

        var sunriseInfo = Gregorian.info(
            sunriseLocal,
            Time.FORMAT_LONG
        );

        var sunsetInfo = Gregorian.info(
            sunsetLocal,
            Time.FORMAT_LONG
        );

        var nowMinutes =
            nowInfo.hour * 60 +
            nowInfo.min;

        var sunriseMinutes =
            sunriseInfo.hour * 60 +
            sunriseInfo.min;

        var sunsetMinutes =
            sunsetInfo.hour * 60 +
            sunsetInfo.min;

        return nowMinutes < sunriseMinutes ||
            nowMinutes >= sunsetMinutes;
    }


    // --------------------------------------------------------
    // Zodiac start day
    // --------------------------------------------------------

    function isZodiacStartDay() {

        var dateInfo = Gregorian.info(
            Time.now(),
            Time.FORMAT_SHORT
        );

        var month = dateInfo.month.toNumber();
        var day = dateInfo.day.toNumber();

        if (month == 3 && day == 21) {
            return true;
        }

        if (month == 4 && day == 20) {
            return true;
        }

        if (month == 5 && day == 21) {
            return true;
        }

        if (month == 6 && day == 21) {
            return true;
        }

        if (month == 7 && day == 23) {
            return true;
        }

        if (month == 8 && day == 23) {
            return true;
        }

        if (month == 9 && day == 23) {
            return true;
        }

        if (month == 10 && day == 23) {
            return true;
        }

        if (month == 11 && day == 22) {
            return true;
        }

        if (month == 12 && day == 22) {
            return true;
        }

        if (month == 1 && day == 20) {
            return true;
        }

        if (month == 2 && day == 19) {
            return true;
        }

        return false;
    }


    // --------------------------------------------------------
    // Update
    // --------------------------------------------------------

    function update() {

        var today = Gregorian.info(
            Time.now(),
            Time.FORMAT_SHORT
        );

        // Moon phase can change during the day,
        // so recalculate whenever update() is called.
        moonPhase = calculateMoonPhase();

        // Zodiac only needs to change when the full calendar
        // date changes.
        var currentDate =
            today.year.toNumber() * 10000 +
            today.month.toNumber() * 100 +
            today.day.toNumber();

        if (lastZodiacDate == null ||
            currentDate != lastZodiacDate) {

            zodiacSign = calculateZodiacSign(
                today.month,
                today.day
            );

            lastZodiacDate = currentDate;
        }
    }


    // ========================================================
    // MOON CALCULATION
    // ========================================================

    function calculateMoonPhase() {

        var now = Time.now().value();

        var elapsedSeconds =
            now - REFERENCE_NEW_MOON;

        var elapsedDays =
            elapsedSeconds / Gregorian.SECONDS_PER_DAY;

        // Determine how many complete moon cycles
        // have elapsed since the reference new moon.
        var completeCycles =
            (elapsedDays / MOON_CYCLE).toNumber();

        // Remove the completed cycles, leaving the
        // current age of the moon within its cycle.
        var moonAge =
            elapsedDays -
            (completeCycles * MOON_CYCLE);

        // Protect against dates before the reference
        // new moon.
        if (moonAge < 0) {
            moonAge += MOON_CYCLE;
        }

        // Divide the lunar cycle into eight equal phases.
        var phaseLength =
            MOON_CYCLE / 8.0;

        var phase =
            (moonAge / phaseLength).toNumber();

        // Keep the result safely within 0-7.
        if (phase < 0) {
            phase = 0;
        }

        if (phase > 7) {
            phase = 7;
        }

        return phase;
    }


    // ========================================================
    // SUNRISE / SUNSET EVENTS
    // ========================================================

    function getSunEvent() {

        if (weatherConditions == null) {
            return SUN_EVENT_NONE;
        }

        var event = DrawWeather.getSunEvent(weatherConditions);

        if (event == SUN_EVENT_SUNRISE) {
            return SUN_EVENT_SUNRISE;
        }

        if (event == SUN_EVENT_SUNSET) {
            return SUN_EVENT_SUNSET;
        }

        return SUN_EVENT_NONE;
    }


    // ========================================================
    // ZODIAC CALCULATION
    // ========================================================

    function calculateZodiacSign(month, day) {

        if ((month == 3 && day >= 21) ||
            (month == 4 && day <= 19)) {

            return ZODIAC_ARIES;
        }

        if ((month == 4 && day >= 20) ||
            (month == 5 && day <= 20)) {

            return ZODIAC_TAURUS;
        }

        if ((month == 5 && day >= 21) ||
            (month == 6 && day <= 20)) {

            return ZODIAC_GEMINI;
        }

        if ((month == 6 && day >= 21) ||
            (month == 7 && day <= 22)) {

            return ZODIAC_CANCER;
        }

        if ((month == 7 && day >= 23) ||
            (month == 8 && day <= 22)) {

            return ZODIAC_LEO;
        }

        if ((month == 8 && day >= 23) ||
            (month == 9 && day <= 22)) {

            return ZODIAC_VIRGO;
        }

        if ((month == 9 && day >= 23) ||
            (month == 10 && day <= 22)) {

            return ZODIAC_LIBRA;
        }

        if ((month == 10 && day >= 23) ||
            (month == 11 && day <= 21)) {

            return ZODIAC_SCORPIO;
        }

        if ((month == 11 && day >= 22) ||
            (month == 12 && day <= 21)) {

            return ZODIAC_SAGITTARIUS;
        }

        if ((month == 12 && day >= 22) ||
            (month == 1 && day <= 19)) {

            return ZODIAC_CAPRICORN;
        }

        if ((month == 1 && day >= 20) ||
            (month == 2 && day <= 18)) {

            return ZODIAC_AQUARIUS;
        }

        if ((month == 2 && day >= 19) ||
            (month == 3 && day <= 20)) {

            return ZODIAC_PISCES;
        }

        return null;
    }


    // ========================================================
    // MOON RESOURCE
    // ========================================================

    // Selection order matters: a sun event can temporarily replace the
    // moon icon, then a configured special event can override the normal
    // phase. The ordinary moon is shown only when night is confirmed.
    function getMoonResource() {

        // --------------------------------------------------------
        // Time-based sunrise / sunset events
        // --------------------------------------------------------

        var sunEvent = getSunEvent();

        if (sunEvent == SUN_EVENT_SUNRISE) {
            return Rez.Drawables.sunrise;
        }

        if (sunEvent == SUN_EVENT_SUNSET) {
            return Rez.Drawables.sunset;
        }


        // --------------------------------------------------------
        // Day-based special moon events
        // --------------------------------------------------------

        var specialEvent = SpecialEvents.getActiveEvent(
            SpecialEvents.getMoonEvents()
        );

        if (specialEvent != null) {
            return specialEvent[:resource];
        }


        // --------------------------------------------------------
        // Normal moon phase
        // --------------------------------------------------------
        //
        // If night/day cannot be determined, do not assume
        // daytime and do not display a moon.
        // --------------------------------------------------------

        var nightState = isNight();

        if (nightState != true) {
            return null;
        }

        switch (moonPhase) {

            case MOON_NEW:
                return Rez.Drawables.moonNew;

            case MOON_WAXING_CRESCENT:
                return Rez.Drawables.moonWaxingCrescent;

            case MOON_FIRST_QUARTER:
                return Rez.Drawables.moonQuarterFirst;

            case MOON_WAXING_GIBBOUS:
                return Rez.Drawables.moonWaxingGibbous;

            case MOON_FULL:
                return Rez.Drawables.moonFull;

            case MOON_WANING_GIBBOUS:
                return Rez.Drawables.moonWaningGibbous;

            case MOON_LAST_QUARTER:
                return Rez.Drawables.moonQuarterLast;

            case MOON_WANING_CRESCENT:
                return Rez.Drawables.moonWaningCrescent;
        }

        return null;
    }


    // ========================================================
    // ZODIAC RESOURCE
    // ========================================================

    // Zodiac overrides are independent of moon overrides. The normal
    // zodiac icon is shown only on the sign's start day, keeping it as a
    // brief date marker rather than a permanent second zodiac display.
    function getZodiacResource() {

        // --------------------------------------------------------
        // Special zodiac events
        // --------------------------------------------------------

        var specialEvent = SpecialEvents.getActiveEvent(
            SpecialEvents.getZodiacEvents()
        );

        if (specialEvent != null) {
            return specialEvent[:resource];
        }


        // --------------------------------------------------------
        // Normal zodiac sign
        // --------------------------------------------------------

        if (!isZodiacStartDay()) {
            return null;
        }

        switch (zodiacSign) {

            case ZODIAC_ARIES:
                return Rez.Drawables.zodiacAries;

            case ZODIAC_TAURUS:
                return Rez.Drawables.zodiacTaurus;

            case ZODIAC_GEMINI:
                return Rez.Drawables.zodiacGemini;

            case ZODIAC_CANCER:
                return Rez.Drawables.zodiacCancer;

            case ZODIAC_LEO:
                return Rez.Drawables.zodiacLeo;

            case ZODIAC_VIRGO:
                return Rez.Drawables.zodiacVirgo;

            case ZODIAC_LIBRA:
                return Rez.Drawables.zodiacLibra;

            case ZODIAC_SCORPIO:
                return Rez.Drawables.zodiacScorpio;

            case ZODIAC_SAGITTARIUS:
                return Rez.Drawables.zodiacSagittarius;

            case ZODIAC_CAPRICORN:
                return Rez.Drawables.zodiacCapricorn;

            case ZODIAC_AQUARIUS:
                return Rez.Drawables.zodiacAquarius;

            case ZODIAC_PISCES:
                return Rez.Drawables.zodiacPisces;
        }

        return null;
    }
}