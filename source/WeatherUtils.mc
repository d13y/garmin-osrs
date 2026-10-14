/*
 * Current-weather display, icon composition, and sun-time helpers.
 *
 * WatchFaceView supplies the current conditions and stored API values.
 * This module formats the displayed metrics, selects/composes the
 * current-condition icon, and provides shared sunrise/sunset logic for
 * both weather icons and Astrology.
 *
 * If required location/weather data is unavailable, return unknown
 * state rather than guessing day/night. That lets dependent icons be
 * hidden and text fields use their placeholder.
 */

using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Weather;
using Toybox.Time;

module DrawWeather {

    // Current weather condition
    var lastCondition = null;
    var lastIsNight = null;

    // Current weather composition
    var weatherImage1 = null;
    var weatherImage2 = null;
    var weatherImage3 = null;
    var weatherText = null;

    // Position offsets for each image
    var weatherX1 = 0;
    var weatherY1 = 0;

    var weatherX2 = 0;
    var weatherY2 = 0;

    var weatherX3 = 0;
    var weatherY3 = 0;


    // Prepare the text shown for each current-weather metric.
    // Keeps weather-specific formatting and availability rules
    // out of WatchFaceView. Returns display strings only.
    // Keep the placeholder as "..." unless both the relevant data and
    // a successful API status are available. This avoids displaying
    // stale stored UV/AQI as though they were fresh observations.
    function getDisplayValues(conditions, uvScore, aqiScore, apiStatus) {

        var temperatureText = "...";
        var humidityText = "...";
        var windText = "...";
        var uvText = "...";
        var airText = "...";

        if (conditions != null && conditions.temperature != null) {
            var temperature = conditions.temperature;
            temperatureText = temperature.format("%d");
        }

        if (conditions != null && conditions.relativeHumidity != null) {
            var humidity = conditions.relativeHumidity;
            humidityText = humidity.format("%d");
        }

        if (conditions != null && conditions.windSpeed != null) {
            var windSpeed = conditions.windSpeed;
            windText = windSpeed.format("%d");
        }

        // Native UV index support requires a newer API level.
        if (conditions != null && uvScore != null && apiStatus != 2) {
            uvText = uvScore.format("%d");
        }

        // Garmin devices do not expose a native air-quality value here.
        if (conditions != null && aqiScore != null && apiStatus != 2) {
            aqiScore = aqiScore / 10;
            airText = aqiScore.format("%d");
        }

        return {
            :temperature => temperatureText,
            :humidity => humidityText,
            :wind => windText,
            :uv => uvText,
            :air => airText
        };
    }


    // Draw a weather metric's text and matching icon.
    // Position and font are supplied by the view; this module
    // owns the repeated weather-metric rendering operation.
    function drawWeatherMetric(
        dc,
        text,
        color,
        icon,
        textX,
        textY,
        iconOffsetX,
        iconOffsetY,
        font
    ) {

        dc.setColor(
            color,
            Graphics.COLOR_TRANSPARENT
        );

        dc.drawText(
            textX,
            textY,
            font,
            text,
            Graphics.TEXT_JUSTIFY_RIGHT
        );

        dc.drawBitmap(
            textX + iconOffsetX,
            textY + iconOffsetY,
            icon
        );
    }


    // Draw the current weather composition
    function drawWeather(dc, conditions, x, y, font) {

        var condition = null;
        var isNight = null;

        if (conditions != null) {
            condition = conditions.condition;
            isNight = getIsNight(conditions);
        }

        // Only rebuild the weather composition
        // if the condition has changed or day/night has changed
        if (condition != lastCondition || isNight != lastIsNight) {

            updateWeather(
                condition,
                isNight);

            lastCondition = condition;
            lastIsNight = isNight;
        }


        // Draw the current composition
        if (weatherImage1 != null) {

            dc.drawBitmap(
                x + weatherX1,
                y + weatherY1,
                weatherImage1
            );
        }

        if (weatherImage2 != null) {

            dc.drawBitmap(
                x + weatherX2,
                y + weatherY2,
                weatherImage2
            );
        }

        if (weatherImage3 != null) {

            dc.drawBitmap(
                x + weatherX3,
                y + weatherY3,
                weatherImage3
            );
        }

        if (weatherText != null) {

            dc.drawText(
                x - 5,
                y,
                font,
                weatherText,
                Graphics.TEXT_JUSTIFY_RIGHT
            );
        }
    }


    // Determine whether it has shifted from day/night
    // Returns true = night, false = day, null = cannot determine.
    function getIsNight(conditions) {

        var sunTimes = getSunTimes(conditions);

        if (sunTimes == null) {
            return null;
        }

        return sunTimes[:nowMinutes] < sunTimes[:sunriseMinutes] or
            sunTimes[:nowMinutes] >= sunTimes[:sunsetMinutes];
    }


    // Return the current local time and local sunrise/sunset times
    // for the weather observation location. Return null if any input
    // needed to calculate them is unavailable.
    // Shared by day/night detection and the sunrise/sunset event window.
    // Return null rather than inventing a fallback when location data or
    // either sun time is unavailable.
    function getSunTimes(conditions) {

        if (conditions == null) {
            return null;
        }

        var location = conditions.observationLocationPosition;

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

        if (sunrise == null or sunset == null) {
            return null;
        }

        // Convert sunrise/sunset from UTC to local time
        // for the weather observation location.
        var sunriseLocal = Time.Gregorian.localMoment(
            location,
            sunrise
        );

        var sunsetLocal = Time.Gregorian.localMoment(
            location,
            sunset
        );

        if (sunriseLocal == null or sunsetLocal == null) {
            return null;
        }

        var nowInfo = Time.Gregorian.info(
            date,
            Time.FORMAT_LONG
        );

        var sunriseInfo = Time.Gregorian.info(
            sunriseLocal,
            Time.FORMAT_LONG
        );

        var sunsetInfo = Time.Gregorian.info(
            sunsetLocal,
            Time.FORMAT_LONG
        );

        var nowMinutes = nowInfo.hour * 60 + nowInfo.min;
        var sunriseMinutes = sunriseInfo.hour * 60 + sunriseInfo.min;
        var sunsetMinutes = sunsetInfo.hour * 60 + sunsetInfo.min;

        return {
            :nowMinutes => nowMinutes,
            :sunriseMinutes => sunriseMinutes,
            :sunsetMinutes => sunsetMinutes
        };
    }


    // Determine whether we are within 15 minutes of sunrise or sunset.
    // Returns a sunrise/sunset marker only inside the configured short
    // event window. Astrology uses this to temporarily replace its moon
    // icon; changing this window affects both features together.
    function getSunEvent(conditions) {

        var SUN_EVENT_SUNRISE = 1;
        var SUN_EVENT_SUNSET = 2;
        var eventWindow = 15;

        var sunTimes = getSunTimes(conditions);

        if (sunTimes == null) {
            return null;
        }

        var nowMinutes = sunTimes[:nowMinutes];
        var sunriseMinutes = sunTimes[:sunriseMinutes];
        var sunsetMinutes = sunTimes[:sunsetMinutes];

        // Sunrise
        if (nowMinutes >= sunriseMinutes - eventWindow and
            nowMinutes <= sunriseMinutes + eventWindow) {

            return SUN_EVENT_SUNRISE;
        }

        // Sunset
        if (nowMinutes >= sunsetMinutes - eventWindow and
            nowMinutes <= sunsetMinutes + eventWindow) {

            return SUN_EVENT_SUNSET;
        }

        // No special event
        return null;
    }

    // Build the weather composition for the current weather condition
    function updateWeather(condition, isNight) {

        clearWeather();


        // No weather condition means weather information is
        // unavailable. Leave the composition completely empty.
        if (condition == null) {
            return;
        }


        switch (condition) {

            // --------------------------------
            // SUNNY
            // --------------------------------

            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_FAIR:

                // We need a known day/night state to choose
                // between the sun and moon.
                if (isNight == null) {
                    return;
                }

                if (isNight) {
                    weatherImage1 = WatchUi.loadResource(
                        Rez.Drawables.moon
                    );
                }
                else {
                    weatherImage1 = WatchUi.loadResource(
                        Rez.Drawables.sun
                    );
                }

                weatherX1 = 0;
                weatherY1 = 0;

                break;

            // --------------------------------
            // PARTLY SUNNY
            // --------------------------------

            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_PARTLY_CLOUDY:

                // We need a known day/night state to choose
                // between the sun and moon.
                if (isNight == null) {
                    return;
                }

                if (isNight) {
                    weatherImage1 = WatchUi.loadResource(
                        Rez.Drawables.moon
                    );
                }
                else {
                    weatherImage1 = WatchUi.loadResource(
                        Rez.Drawables.sun
                    );
                }

                weatherX1 = -4;
                weatherY1 = 0;


                weatherImage2 = WatchUi.loadResource(
                    Rez.Drawables.cloud
                );

                weatherX2 = 4;
                weatherY2 = 9;

                break;

            // --------------------------------
            // CLOUDY
            // --------------------------------

            case Weather.CONDITION_THIN_CLOUDS:
            case Weather.CONDITION_MOSTLY_CLOUDY:
            case Weather.CONDITION_CLOUDY:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.cloud
                );

                weatherX1 = 0;
                weatherY1 = 5;

                break;         

            
            // --------------------------------
            // RAIN (LIGHT)
            // --------------------------------

            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_LIGHT_SHOWERS:
            case Weather.CONDITION_DRIZZLE:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.rainLight
                );

                weatherX1 = 2;
                weatherY1 = 12;

                weatherImage2 = WatchUi.loadResource(
                    Rez.Drawables.cloudDark
                );

                weatherX2 = 0;
                weatherY2 = 0;

                break;      

            // --------------------------------
            // RAIN
            // --------------------------------

            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_SHOWERS:
            case Weather.CONDITION_SCATTERED_SHOWERS:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.rain
                );

                weatherX1 = 2;
                weatherY1 = 12;

                weatherImage2 = WatchUi.loadResource(
                    Rez.Drawables.cloudDark
                );

                weatherX2 = 0;
                weatherY2 = 0;

                break;


            // --------------------------------
            // RAIN (HEAVY)
            // --------------------------------

            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_HEAVY_SHOWERS:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.rainLight
                );

                weatherX1 = 2;
                weatherY1 = 12;

                weatherImage2 = WatchUi.loadResource(
                    Rez.Drawables.rainHeavy
                );

                weatherX2 = 2;
                weatherY2 = 12;

                weatherImage3 = WatchUi.loadResource(
                    Rez.Drawables.cloudDark
                );

                weatherX3 = 0;
                weatherY3 = 0;

                break; 
            
            
            // --------------------------------
            // THUNDERSTORMS
            // --------------------------------

            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_CHANCE_OF_THUNDERSTORMS:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.rain
                );

                weatherX1 = 2;
                weatherY1 = 12;

                weatherImage2 = WatchUi.loadResource(
                    Rez.Drawables.thunder
                );

                weatherX2 = 8;
                weatherY2 = 12;

                weatherImage3 = WatchUi.loadResource(
                    Rez.Drawables.cloudDark
                );

                weatherX3 = 0;
                weatherY3 = 0;

                break;

            // --------------------------------
            // SNOW
            // --------------------------------

            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_FLURRIES:
            case Weather.CONDITION_CHANCE_OF_SNOW:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.snow
                );

                weatherX1 = 0;
                weatherY1 = 14;

                weatherImage2 = WatchUi.loadResource(
                    Rez.Drawables.cloud
                );

                weatherX2 = 0;
                weatherY2 = 0;

                break;


            // --------------------------------
            // SNOW (HEAVY)
            // --------------------------------

            case Weather.CONDITION_HEAVY_SNOW:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.snowHeavy
                );

                weatherX1 = 0;
                weatherY1 = 14;

                weatherImage2 = WatchUi.loadResource(
                    Rez.Drawables.cloud
                );

                weatherX2 = 0;
                weatherY2 = 0;

                break;


            // --------------------------------
            // SLEET
            // --------------------------------

            case Weather.CONDITION_WINTRY_MIX:
            case Weather.CONDITION_LIGHT_RAIN_SNOW:
            case Weather.CONDITION_HEAVY_RAIN_SNOW:
            case Weather.CONDITION_RAIN_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_ICE_SNOW:
            case Weather.CONDITION_SLEET:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.sleet
                );

                weatherX1 = 0;
                weatherY1 = 11;

                weatherImage2 = WatchUi.loadResource(
                    Rez.Drawables.cloudDark
                );

                weatherX2 = 0;
                weatherY2 = 0;

                break;

            
            // --------------------------------
            // HAIL
            // --------------------------------

            case Weather.CONDITION_HAIL:
            case Weather.CONDITION_FREEZING_RAIN:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.hail
                );

                weatherX1 = 0;
                weatherY1 = 14;

                weatherImage2 = WatchUi.loadResource(
                    Rez.Drawables.cloudDark
                );

                weatherX2 = 0;
                weatherY2 = 0;

                break;


            // --------------------------------
            // ICE
            // --------------------------------

            case Weather.CONDITION_ICE:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.ice
                );

                weatherX1 = 1;
                weatherY1 = 0;

                break;


            // --------------------------------
            // FOG
            // --------------------------------

            case Weather.CONDITION_FOG:
            case Weather.CONDITION_MIST:
            case Weather.CONDITION_HAZE:
            case Weather.CONDITION_HAZY:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.fog
                );

                weatherX1 = 0;
                weatherY1 = 5;

                break;

            // --------------------------------
            // SMOG/SMOKE
            // --------------------------------

            case Weather.CONDITION_SMOKE:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.smoke
                );

                weatherX1 = 0;
                weatherY1 = 0;

                break;


            // --------------------------------
            // DUSTY
            // --------------------------------

            case Weather.CONDITION_DUST:
            case Weather.CONDITION_SAND:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.dust
                );

                weatherX1 = 0;
                weatherY1 = 0;

                break;

            // --------------------------------
            // SANDSTORM
            // --------------------------------

            case Weather.CONDITION_SANDSTORM:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.sandstorm
                );

                weatherX1 = 0;
                weatherY1 = 0;

                break;


            // --------------------------------
            // WINDY
            // --------------------------------

            case Weather.CONDITION_WINDY:
            case Weather.CONDITION_SQUALL:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.gust
                );

                weatherX1 = 0;
                weatherY1 = 3;

                break;


            // --------------------------------
            // HURRICANE
            // --------------------------------

            case Weather.CONDITION_HURRICANE:
            case Weather.CONDITION_TROPICAL_STORM:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.hurricane
                );

                weatherX1 = 0;
                weatherY1 = 0;

                break;


            // --------------------------------
            // TORNADO
            // --------------------------------

            case Weather.CONDITION_TORNADO:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.tornado
                );

                weatherX1 = 0;
                weatherY1 = 0;

                break;

            // --------------------------------
            // VOLCANO
            // --------------------------------

            case Weather.CONDITION_VOLCANIC_ASH:

                weatherImage1 = WatchUi.loadResource(
                    Rez.Drawables.volcano
                );

                weatherX1 = 0;
                weatherY1 = 0;

                break;


            // --------------------------------
            // UNKNOWN
            // --------------------------------

            case Weather.CONDITION_UNKNOWN:
            case Weather.CONDITION_UNKNOWN_PRECIPITATION:

                weatherText = "...";

                break;


            // --------------------------------
            // DEFAULT
            // --------------------------------

            default:

                weatherText = "...";

                break;
        }
    }


    // Clear the current weather composition
    function clearWeather() {

        weatherImage1 = null;
        weatherImage2 = null;
        weatherImage3 = null;
        weatherText = null;

        weatherX1 = 0;
        weatherY1 = 0;

        weatherX2 = 0;
        weatherY2 = 0;

        weatherX3 = 0;
        weatherY3 = 0;
    }
}