/*
 * Air-quality API adapter.
 *
 * This background-only class obtains the watch's current weather
 * observation location and requests UV index and European AQI from
 * Open-Meteo. It reports failures through the supplied callback too,
 * so BackgroundService can keep its stored values and record status.
 *
 * Keep networking here; refresh timing and persistent storage belong
 * in Background.mc.
 */

using Toybox.Communications;
using Toybox.Weather;
using Toybox.Lang;

(:background)
class API {

    // callback is supplied by BackgroundService. Keep this method
    // asynchronous: the background task handles the response later.
    function getAirQuality(callback as Lang.Method) {

        var conditions =
            Weather.getCurrentConditions();

        // --------------------------------------------------------
        // Weather/location unavailable
        // --------------------------------------------------------
        //
        // The request cannot be made without a valid observation
        // location. Tell Background about the failure rather than
        // silently returning.
        // --------------------------------------------------------

        if (conditions == null) {

            callback.invoke(
                -1,
                null
            );

            return;
        }

        var location =
            conditions.observationLocationPosition;

        if (location == null) {

            callback.invoke(
                -1,
                null
            );

            return;
        }


        // --------------------------------------------------------
        // Build request
        // --------------------------------------------------------

        var coordinates =
            location.toDegrees();

        var latitude =
            coordinates[0];

        var longitude =
            coordinates[1];

        var url =
            "https://air-quality-api.open-meteo.com/v1/air-quality" +
            "?latitude=" +
            latitude.format("%0.4f") +
            "&longitude=" +
            longitude.format("%0.4f") +
            "&current=uv_index,european_aqi" +
            "&timezone=auto";

        var options = {

            :method =>
                Communications.HTTP_REQUEST_METHOD_GET,

            :responseType =>
                Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };


        // --------------------------------------------------------
        // Make request
        // --------------------------------------------------------
        //
        // The response callback receives:
        //
        //   responseCode
        //   data
        //
        // Background handles both successful and failed
        // responses.
        // --------------------------------------------------------

        Communications.makeWebRequest(
            url,
            null,
            options,
            callback
        );
    }
}