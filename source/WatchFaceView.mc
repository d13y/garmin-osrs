/*
 * Main watch-face view and rendering coordinator.
 *
 * This class reads current device data, passes weather conditions to
 * Astrology and DrawWeather, then draws the layout in screen order.
 * Feature-specific calculations live in OrbUtils, DrawingUtils,
 * WeatherUtils, Astrology, and SpecialEvents to keep this view focused
 * on coordinating data and placing the resulting images and text.
 *
 * Layout coordinates and orb configuration below are the main places
 * to adjust the face's appearance without changing feature logic.
 */

using Toybox.Graphics;
using Toybox.WatchUi;
using Toybox.System;
using Toybox.Activity;
using Toybox.ActivityMonitor;
using Toybox.Position;
using Toybox.Time.Gregorian;
using Toybox.Weather;
using Toybox.Application.Storage;

class WatchFaceView extends WatchUi.WatchFace {

    // --------------------------------------------------------
    // Caches
    // --------------------------------------------------------

    var heartCache;
    var stepsCache;
    var bodyCache;
    var energyCache;
    var stressCache;

    var batteryCache;

    var astrologyCache;


    // --------------------------------------------------------
    // Drawing buffers
    // --------------------------------------------------------

    var rotatedTextBuffer;
    var compassBuffer;


    // --------------------------------------------------------
    // Static resources
    // --------------------------------------------------------

    var metricOrb;
    var miniMap;
    var imageMap;
    var compassOrb;
    var batteryCharge;
    var humid;
    var wind;
    var uv;
    var air;

    var moon;
    var zodiac;    

    // --------------------------------------------------------
    // Fonts
    // --------------------------------------------------------

    var osrsMetricFont;
    var osrsTimeFont;
    var osrsDateFont;
    var osrsUnitFont;

    // --------------------------------------------------------
    // Layout
    // --------------------------------------------------------
    // These coordinates are tuned for the 320x360 Venu Sq 2 display.
    // Adjust the relevant x/y pair when moving an element; keep the
    // orb configuration offsets below aligned with their metric icons.

    var orbX = 12;
    var orbY = 10;
    var orbYstep = 70;

    var mapX = 120;
    var mapY = 10;

    var compassX = 145;
    var compassY = 10;

    var batteryX = 285;
    var batteryY = 11;

    var notifyX = 293;
    var notifyY = 32;

    var moonX = 275;
    var moonY = 140;

    var zodiacX = 245;
    var zodiacY = 165;

    var timeX = 225;
    var timeY = 200;

    var dateX = 275;
    var dateY = 210;

    var dayX = 275;
    var dayY = 345;

    var tempX = 299;
    var tempY = 210;

    var weatherX = 279;
    var weatherY = 234;

    var unitsX = 295;
    var unitsY = 269;


    // --------------------------------------------------------
    // Orb configuration
    // --------------------------------------------------------

    var orbs;


    // --------------------------------------------------------
    // Initialise
    // --------------------------------------------------------

    function initialize() {

        WatchFace.initialize();


        // ----------------------------------------------------
        // Create resource caches
        // ----------------------------------------------------

        heartCache = new ResourceCache();
        stepsCache = new ResourceCache();
        bodyCache = new ResourceCache();
        energyCache = new ResourceCache();
        stressCache = new ResourceCache();

        batteryCache = new ResourceCache();

        astrologyCache = new Astrology();



        // ----------------------------------------------------
        // Create drawing buffers
        // ----------------------------------------------------

        rotatedTextBuffer = Graphics.createBufferedBitmap({
            :width => 100,
            :height => 40
        }).get();

        compassBuffer = Graphics.createBufferedBitmap({
            :width => 10,
            :height => 18
        }).get();


        // ----------------------------------------------------
        // Load static resources
        // ----------------------------------------------------

        metricOrb = WatchUi.loadResource(
            Rez.Drawables.metricOrb
        );

        imageMap = WatchUi.loadResource(
            Rez.Drawables.imageMap
        );

        miniMap = WatchUi.loadResource(
            Rez.Drawables.miniMap
        );

        compassOrb = WatchUi.loadResource(
            Rez.Drawables.compassOrb
        );

        batteryCharge = WatchUi.loadResource(
            Rez.Drawables.powerUp
        );

        humid = WatchUi.loadResource(
            Rez.Drawables.humid
        );

        wind = WatchUi.loadResource(
            Rez.Drawables.wind
        );

        uv = WatchUi.loadResource(
            Rez.Drawables.uv
        );

        air = WatchUi.loadResource(
            Rez.Drawables.air
        );

        // ----------------------------------------------------
        // Load fonts
        // ----------------------------------------------------

        osrsMetricFont = WatchUi.loadResource(
            Rez.Fonts.osrsMetrics
        );

        osrsTimeFont = WatchUi.loadResource(
            Rez.Fonts.osrsTime
        );

        osrsDateFont = WatchUi.loadResource(
            Rez.Fonts.osrsDate
        );

        osrsUnitFont = WatchUi.loadResource(
            Rez.Fonts.osrsUnits
        );


        // ----------------------------------------------------
        // Configure orbs
        // ----------------------------------------------------

        var noThresholds = [];

        orbs = [

            {
                :x => orbX,
                :y => orbY,

                :imageOffsetX => 53,
                :imageOffsetY => 14,

                :placeholder => "...",

                :thresholds => noThresholds,

                :images => [
                    Rez.Drawables.heart1
                ],

                :off => Rez.Drawables.heart0
            },

            {
                :x => orbX,
                :y => orbY + (1*orbYstep),

                :imageOffsetX => 55,
                :imageOffsetY => 12,

                :placeholder => "...",

                :thresholds => noThresholds,

                :images => [
                    Rez.Drawables.steps1
                ],

                :off => Rez.Drawables.steps0
            },

            {
                :x => orbX,
                :y => orbY + (2*orbYstep),

                :imageOffsetX => 53,
                :imageOffsetY => 12,

                :placeholder => "...",

                :thresholds => noThresholds,

                :images => [
                    Rez.Drawables.body1
                ],

                :off => Rez.Drawables.body0
            },

            {
                :x => orbX,
                :y => orbY + (3*orbYstep),

                :imageOffsetX => 54,
                :imageOffsetY => 10,

                :placeholder => "...",

                :thresholds => noThresholds,

                :images => [
                    Rez.Drawables.energy1
                ],

                :off => Rez.Drawables.energy0
            },

            {
                :x => orbX,
                :y => orbY + (4*orbYstep),

                :imageOffsetX => 53,
                :imageOffsetY => 16,

                :placeholder => "...",

                :thresholds => noThresholds,

                :images => [
                    Rez.Drawables.stress1
                ],

                :off => Rez.Drawables.stress0
            }
        ];
    }


    // --------------------------------------------------------
    // Draw notifications
    // --------------------------------------------------------

    function drawNotifications(dc, notificationCount) {

        if (notificationCount > 0) {

            var notification = WatchUi.loadResource(
                Rez.Drawables.notify
            );

            dc.drawBitmap(
                notifyX,
                notifyY,
                notification
            );
        }
    }


    // --------------------------------------------------------
    // Draw compass
    // --------------------------------------------------------

    function drawCompass(dc, positionInfo) {

        dc.drawBitmap(
            compassX,
            compassY,
            compassOrb
        );


        if (positionInfo != null && positionInfo.heading != null) {

            var compassNeedle = WatchUi.loadResource(
                Rez.Drawables.compassNeedle
            );

            DrawingUtils.drawRotatedBitmap(
                dc,
                compassX + 16,
                compassY + 17,
                compassNeedle,
                positionInfo.heading,
                compassBuffer
            );
        }
    }

    // --------------------------------------------------------
    // Draw time
    // --------------------------------------------------------

    function drawTime(dc, hour, minute) {

        var hourText = hour.format("%02d");
        var minuteText = minute.format("%02d");


        dc.setColor(
            0xFFFF00,
            Graphics.COLOR_TRANSPARENT
        );


        dc.drawText(
            timeX,
            timeY,
            osrsTimeFont,
            hourText,
            Graphics.TEXT_JUSTIFY_RIGHT
        );

        dc.drawText(
            timeX,
            timeY + 70,
            osrsTimeFont,
            minuteText,
            Graphics.TEXT_JUSTIFY_RIGHT
        );
    }


    // --------------------------------------------------------
    // Draw date
    // --------------------------------------------------------

    function drawDate(dc, dayOfWeek, dayOfMonth) {

        var weekdays = [
            "SUN",
            "MON",
            "TUE",
            "WED",
            "THU",
            "FRI",
            "SAT"
        ];

        var dayText = weekdays[dayOfWeek];
        var dateText = dayOfMonth.format("%02d");

        // T appears slightly lower in the font.
        var dayOffset = 0;

        if (dayText == "TUE" || dayText == "THU") {
            dayOffset = -3;
        }

        dc.setColor(
            0xFFFF00,
            Graphics.COLOR_TRANSPARENT
        );

        DrawingUtils.drawRotatedText(
            dc,
            dateX,
            dateY,
            osrsDateFont,
            dateText,
            -2,
            rotatedTextBuffer,
            1
        );

        DrawingUtils.drawRotatedText(
            dc,
            dayX,
            dayY + dayOffset,
            osrsDateFont,
            dayText,
            -2,
            rotatedTextBuffer,
            0
        );

    }



    // --------------------------------------------------------
    // Draw battery
    // --------------------------------------------------------

    function drawBattery(dc, battery, charging) {

        var batteryThresholds = [
            0,
            25,
            50,
            75,
            100
        ];

        var batteryImages = [
            Rez.Drawables.power0,
            Rez.Drawables.power25,
            Rez.Drawables.power50,
            Rez.Drawables.power75,
            Rez.Drawables.power100
        ];


        var batteryImageId = batteryImages[
            batteryImages.size() - 1
        ];

        for (
            var i = 0;
            i < batteryThresholds.size();
            i += 1
        ) {

        if (battery < batteryThresholds[i]) {

            batteryImageId = batteryImages[i];
            break;
        }
        }

        var batteryImage = batteryCache.get(
            batteryImageId
        );


        dc.drawBitmap(
            batteryX,
            batteryY,
            batteryImage
        );


        if (charging) {

            dc.drawBitmap(
                batteryX - 10,
                batteryY + 2,
                batteryCharge
            );
        }
    }


    // --------------------------------------------------------
    // Main update
    // --------------------------------------------------------

    // Garmin calls this to redraw the face. Keep the sequence here
    // deliberate: read device data, resolve feature state, then draw.
    function onUpdate(dc) {

        // ----------------------------------------------------
        // Clear screen
        // ----------------------------------------------------

        dc.clearClip();

        dc.setColor(
            Graphics.COLOR_BLACK,
            Graphics.COLOR_BLACK
        );

        dc.clear();


        // ----------------------------------------------------
        // Get API values
        // ----------------------------------------------------
        var aqiScore = Storage.getValue("air_quality_aqi");
        var uvScore = Storage.getValue("air_quality_uv");
        var apiStatus = Storage.getValue("air_quality_status");


        // ----------------------------------------------------
        // Get time
        // ----------------------------------------------------

        var clockTime = System.getClockTime();

        var hour = clockTime.hour;
        var minute = clockTime.min;
        var second = clockTime.sec;


        // ----------------------------------------------------
        // Get date
        // ----------------------------------------------------

        var today = Gregorian.info(
            Time.now(),
            Time.FORMAT_SHORT
        );

        var dayOfWeek =
            today.day_of_week - 1;

        var dayOfMonth =
            today.day;


        // ----------------------------------------------------
        // Get activity data
        // ----------------------------------------------------

        var activityInfo =
            Activity.getActivityInfo();

        var monitorInfo =
            ActivityMonitor.getInfo();

        var bodyBattery =
            OrbUtils.getBodyBattery();


        var heartRate =
            activityInfo.currentHeartRate;

        var steps =
            monitorInfo.steps;

        var energy =
            monitorInfo.calories;

        var body =
            bodyBattery;

        var stress =
            monitorInfo.stressScore;


        // ----------------------------------------------------
        // Determine whether watch is worn
        // ----------------------------------------------------

        // Heart-rate availability is used as a practical worn-state
        // signal. If the device reports no HR, orb helpers display their
        // configured placeholder rather than implying a live reading.
        var watchWorn =
            heartRate != null;


        // ----------------------------------------------------
        // Notifications
        // ----------------------------------------------------

        var notificationCount =
            System.getDeviceSettings().notificationCount;


        // ----------------------------------------------------
        // Position
        // ----------------------------------------------------

        var positionInfo =
            Position.getInfo();


        // ----------------------------------------------------
        // Battery
        // ----------------------------------------------------

        var systemStats =
            System.getSystemStats();

        var battery =
            systemStats.battery;

        var charging =
            systemStats.charging;

        // --------------------------------------------------------
        // Get weather data
        // --------------------------------------------------------

        // Share the same current conditions with both weather rendering
        // and Astrology so sunrise/sunset decisions use one location/data
        // source during this update.
        var conditions = Weather.getCurrentConditions();
        astrologyCache.setWeatherConditions(conditions);

        var moonResource = astrologyCache.getMoonResource();
        var zodiacResource = astrologyCache.getZodiacResource();

        if (moonResource != null) {
            moon = WatchUi.loadResource(moonResource);
        } else {
            moon = null;
        }
        if (zodiacResource != null) {
            zodiac = WatchUi.loadResource(zodiacResource);
        } else {
            zodiac = null;
        }

        var weatherDisplay = DrawWeather.getDisplayValues(
            conditions,
            uvScore,
            aqiScore,
            apiStatus
        );

        var temperatureText = weatherDisplay[:temperature];
        var humidityText = weatherDisplay[:humidity];
        var windText = weatherDisplay[:wind];
        var uvText = weatherDisplay[:uv];
        var airText = weatherDisplay[:air];

        // ----------------------------------------------------
        // Draw background & image
        // ----------------------------------------------------

        dc.drawBitmap(
            mapX + 5,
            mapY,
            imageMap
        );

        dc.drawBitmap(
            mapX,
            mapY,
            miniMap
        );


        // ----------------------------------------------------
        // Draw compass
        // ----------------------------------------------------

        drawCompass(
            dc,
            positionInfo
        );


        // ----------------------------------------------------
        // Draw notifications
        // ----------------------------------------------------

        drawNotifications(
            dc,
            notificationCount
        );


        // ----------------------------------------------------
        // Draw time
        // ----------------------------------------------------

        drawTime(
            dc,
            hour,
            minute
        );


        // ----------------------------------------------------
        // Draw date
        // ----------------------------------------------------

        drawDate(
            dc,
            dayOfWeek,
            dayOfMonth
        );

        // ----------------------------------------------------
        // Draw Events (Moon, Zodiac, etc)
        // ----------------------------------------------------

        if (moon != null) {
            DrawingUtils.drawOrbEvent(
                dc,
                moonX,
                moonY,
                moon,
                WatchUi.loadResource(Rez.Drawables.mapOrb)
            );
        }

        if (zodiac != null) {
            DrawingUtils.drawOrbEvent(
                dc,
                zodiacX,
                zodiacY,
                zodiac,
                WatchUi.loadResource(Rez.Drawables.mapOrb)
            );
        }

        // ----------------------------------------------------
        // Draw temperature
        // ----------------------------------------------------

        dc.drawText(
            tempX,
            tempY,
            osrsMetricFont,
            temperatureText,
            Graphics.TEXT_JUSTIFY_RIGHT
        );

        DrawingUtils.drawDegreeSymbol(
            dc,
            tempX + 1,
            tempY + 1
        );

        // ----------------------------------------------------
        // Draw weather image
        // ----------------------------------------------------
        DrawWeather.drawWeather(
            dc,
            conditions,
            weatherX,
            weatherY,
            osrsMetricFont
        );

        // ----------------------------------------------------
        // Draw weather metrics
        // ----------------------------------------------------

        DrawWeather.drawWeatherMetric(
            dc,
            uvText,
            Graphics.COLOR_ORANGE,
            uv,
            unitsX,
            unitsY,
            6,
            5,
            osrsMetricFont
        );

        DrawWeather.drawWeatherMetric(
            dc,
            airText,
            Graphics.COLOR_LT_GRAY,
            air,
            unitsX,
            unitsY + 19,
            6,
            5,
            osrsMetricFont
        );

        DrawWeather.drawWeatherMetric(
            dc,
            humidityText,
            Graphics.COLOR_BLUE,
            humid,
            unitsX,
            unitsY + 38,
            6,
            5,
            osrsMetricFont
        );

        DrawWeather.drawWeatherMetric(
            dc,
            windText,
            Graphics.COLOR_WHITE,
            wind,
            unitsX,
            unitsY + 57,
            5,
            5,
            osrsMetricFont
        );


        // ----------------------------------------------------
        // Draw orbs
        // ----------------------------------------------------

        OrbUtils.drawOrbs(
            dc,
            [heartRate, steps, body, energy, stress],
            orbs,
            [heartCache, stepsCache, bodyCache, energyCache, stressCache],
            metricOrb,
            watchWorn,
            osrsMetricFont
        );


        // ----------------------------------------------------
        // Draw battery
        // ----------------------------------------------------

        drawBattery(
            dc,
            battery,
            charging
        );


        // ----------------------------------------------------
        // Draw minute border
        // ----------------------------------------------------

        DrawingUtils.drawMinuteBorder(
            dc,
            second
        );


    }
}