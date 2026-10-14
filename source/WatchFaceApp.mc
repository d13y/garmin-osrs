/*
 * Garmin application entry point.
 *
 * Registers periodic background opportunities and provides the main
 * watch-face view plus the background service delegate. The temporal
 * event interval controls how often Garmin may wake the service; the
 * actual API throttle is enforced separately in Background.mc.
 */

using Toybox.Application;
using Toybox.Background;
using Toybox.Time;

class WatchFaceApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {

        // Ask Garmin for a background opportunity every five minutes.
        // BackgroundService applies its own 15-minute attempt throttle.
        Background.registerForTemporalEvent(
            new Time.Duration(5 * 60)
        );

        return [ new WatchFaceView() ];
    }

    function getServiceDelegate() {
        return [ new BackgroundService() ];
    }
}

