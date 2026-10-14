/*
 * Background refresh and persistence for air-quality data.
 *
 * WatchFaceApp schedules temporal events; this service decides whether
 * enough time has passed to make another request, calls API.mc, and
 * stores successful values for the foreground watch face.
 *
 * The refresh interval is a throttle, not a promise that Garmin will
 * run the background task at an exact time. Failed requests should not
 * erase the last known UV/AQI values.
 */

using Toybox.System;
using Toybox.Background;
using Toybox.Time;
using Toybox.Application.Storage;
using Toybox.Lang;

(:background)
class BackgroundService extends System.ServiceDelegate {

    // ========================================
    // Refresh settings
    // ========================================

    // Minimum time between attempts. WatchFaceApp's temporal event
    // may run more frequently; this check is the authoritative throttle.
    const REFRESH_INTERVAL = 15 * 60;


    // ========================================
    // Storage keys
    // ========================================

    const LAST_ATTEMPT_KEY =
        "air_quality_last_attempt";

    const LAST_SUCCESS_KEY =
        "air_quality_last_success";

    const API_STATUS_KEY =
        "air_quality_api_status";

    const AQI_KEY =
        "air_quality_aqi";

    const UV_KEY =
        "air_quality_uv";


    // ========================================
    // API status values
    // ========================================

    const STATUS_NO_ATTEMPT =
        0;

    const STATUS_SUCCESS =
        1;

    const STATUS_FAILED =
        2;


    // ========================================
    // Initialise
    // ========================================

    function initialize() {

        ServiceDelegate.initialize();
    }


    // ========================================
    // Background event
    // ========================================

    function onTemporalEvent() {

        // ------------------------------------
        // Get current time
        // ------------------------------------

        var now =
            Time.now().value();


        // ------------------------------------
        // Get last attempt
        // ------------------------------------

        var lastAttempt =
            Storage.getValue(
                LAST_ATTEMPT_KEY
            );

        if (lastAttempt == null) {

            lastAttempt = 0;
        }


        var difference =
            now - lastAttempt;


        // ------------------------------------
        // Check refresh interval
        // ------------------------------------

        if (difference >= REFRESH_INTERVAL) {


            // Record the attempt before starting the request so repeated
            // background wake-ups do not launch duplicate requests if the
            // network response is slow or unavailable.
            // --------------------------------

            Storage.setValue(
                LAST_ATTEMPT_KEY,
                now
            );


            // --------------------------------
            // Request air quality via API
            // --------------------------------

            var api =
                new API();

            api.getAirQuality(
                method(:onAirQualityResponse)
            );

        } else {


            Background.exit(null);
        }
    }


    // ========================================
    // API response
    // ========================================

    function onAirQualityResponse(
        responseCode as Lang.Number,
        data as Null or Lang.Dictionary or Lang.String
    ) as Void {


        // ------------------------------------
        // Check HTTP response
        // ------------------------------------

        // Do not clear previously stored UV/AQI on failure. The status
        // flag tells the foreground view not to present old readings as
        // current, while preserving them for recovery/debugging.
        if (responseCode != 200) {


            Storage.setValue(
                API_STATUS_KEY,
                STATUS_FAILED
            );


            Background.exit(null);
            return;
        }


        // ------------------------------------
        // Check response data
        // ------------------------------------

        if (data == null) {


            Storage.setValue(
                API_STATUS_KEY,
                STATUS_FAILED
            );


            Background.exit(null);
            return;
        }


        // ------------------------------------
        // Convert response to Dictionary
        // ------------------------------------

        var response =
            data as Lang.Dictionary;


        // ------------------------------------
        // Extract current data
        // ------------------------------------

        var current =
            response["current"];


        if (current == null) {

              Storage.setValue(
                API_STATUS_KEY,
                STATUS_FAILED
            );


            Background.exit(null);
            return;
        }


        // ------------------------------------
        // Extract AQI
        // ------------------------------------

        var aqi =
            current["european_aqi"];


        // ------------------------------------
        // Extract UV
        // ------------------------------------

        var uv =
            current["uv_index"];


        if (aqi == null || uv == null) {

            Storage.setValue(
                API_STATUS_KEY,
                STATUS_FAILED
            );


            Background.exit(null);
            return;
        }


        // ------------------------------------
        // Store successful values
        // ------------------------------------

        Storage.setValue(
            AQI_KEY,
            aqi
        );


        Storage.setValue(
            UV_KEY,
            uv
        );


        // ------------------------------------
        // Record successful request
        // ------------------------------------

        Storage.setValue(
            LAST_SUCCESS_KEY,
            Time.now().value()
        );


        Storage.setValue(
            API_STATUS_KEY,
            STATUS_SUCCESS
        );


        // ------------------------------------
        // Finish background task
        // ------------------------------------

        Background.exit(null);
    }
}