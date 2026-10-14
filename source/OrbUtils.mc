/*
 * Activity-orb helpers and the shared resource cache.
 *
 * This module formats orb values, maps values to image states, and draws
 * the configured metric orbs. WatchFaceView supplies the current metric
 * values, positions, resource IDs, and per-orb caches.
 *
 * ResourceCache is a top-level class in this file so both orb drawing
 * and WatchFaceView's battery indicator can use it.
 */

using Toybox.Graphics;
using Toybox.WatchUi;
using Toybox.SensorHistory;


module OrbUtils {

    // Retrieve the latest Body Battery sample for its orb.
    function getBodyBattery() {

        var iterator = SensorHistory.getBodyBatteryHistory({
            :period => 1
        });

        if (iterator != null) {

            var sample = iterator.next();

            if (sample != null) {
                return sample.data;
            }
        }

        return null;
    }


    /*
     * ========================================================
     * GET STATE INDEX
     * ========================================================
     *
     * Determines which image state should be used.
     *
     * Example:
     *
     * thresholds = [25, 50, 75, 100]
     *
     * 0-24   -> image 0
     * 25-49  -> image 1
     * 50-74  -> image 2
     * 75-99  -> image 3
     * 100+   -> image 4
     *
     * The number of images must therefore be one greater
     * than the number of thresholds.
     */

    // Thresholds are upper bounds: the first threshold greater than
    // the value determines the image index. Keep image arrays in the
    // same low-to-high order as these thresholds.
    function getStateIndex(value, thresholds) {

        if (thresholds.size() == 0) {
            return 0;
        }

        for (var i = 0; i < thresholds.size(); i += 1) {

            if (value < thresholds[i]) {
                return i;
            }
        }

        return thresholds.size();
    }


    /*
     * ========================================================
     * GET STATE IMAGE ID
     * ========================================================
     *
     * Uses a value and threshold list to select one resource
     * ID from the supplied image list.
     *
     * This does NOT load the image.
     */

    function getStateImageId(value, thresholds, images) {

        var index = getStateIndex(
            value,
            thresholds
        );

        return images[index];
    }


    /*
     * ========================================================
     * FORMAT ORB VALUE
     * ========================================================
     *
     * Converts an orb value into the text displayed beside
     * the orb.
     */

    function formatOrbValue(value, placeholder) {

        if (value == null || value == 0) {
            return placeholder;
        }

        if (value >= 10000) {
            return (value / 1000.0).format("%.0f") + "K";
        }

        if (value >= 1000) {
            return (value / 1000.0).format("%.1f") + "K";
        }

        return value.format("%d");
    }


    /*
     * ========================================================
     * DRAW ALL CONFIGURED ORBS
     * ========================================================
     *
     * Draws each orb's shared background, then delegates the
     * metric-specific image and text to drawOrb(). The values
     * and caches must follow the same order as the configuration.
     */

    // Draws each configured metric using matching value, cache, and
    // position entries. Keep these parallel arrays aligned by index.
    function drawOrbs(
        dc,
        values,
        orbs,
        caches,
        metricOrb,
        watchWorn,
        font
    ) {

        for (var i = 0; i < orbs.size(); i += 1) {

            var orb = orbs[i];

            dc.drawBitmap(
                orb[:x],
                orb[:y],
                metricOrb
            );

            drawOrb(
                dc,
                values[i],
                orb,
                caches[i],
                watchWorn,
                font
            );
        }
    }


    /*
     * ========================================================
     * DRAW ORB
     * ========================================================
     *
     * Determines which orb image is required, obtains it from
     * the supplied ResourceCache, then draws the orb and value.
     *
     * The cache therefore handles loading.
     *
     * This function does NOT preload any orb resources.
     */

    function drawOrb(
        dc,
        value,
        orb,
        cache,
        watchWorn,
        font
    ) {

        var imageId;


        /*
         * ----------------------------------------------
         * Determine which resource ID we need.
         * ----------------------------------------------
         *
         * If the watch isn't worn, or the value is zero/null,
         * use the orb's "off" image.
         */

        if (
            !watchWorn ||
            value == null ||
            value == 0
        ) {

            imageId = orb[:off];

        } else {

            imageId = getStateImageId(
                value,
                orb[:thresholds],
                orb[:images]
            );
        }


        /*
         * ----------------------------------------------
         * Get the image from the cache.
         * ----------------------------------------------
         *
         * If this is the same image as last time, the cache
         * simply returns the existing bitmap.
         *
         * If it has changed, ResourceCache loads the new one.
         */

        var image = cache.get(
            imageId
        );


        /*
         * ----------------------------------------------
         * Draw orb.
         * ----------------------------------------------
         */

        dc.drawBitmap(
            orb[:x] + orb[:imageOffsetX],
            orb[:y] + orb[:imageOffsetY],
            image
        );


        /*
         * ----------------------------------------------
         * Determine displayed value.
         * ----------------------------------------------
         */

        var valueText;

        if (!watchWorn) {

            valueText = orb[:placeholder];

        } else {

            valueText = formatOrbValue(
                value,
                orb[:placeholder]
            );
        }


        /*
         * ----------------------------------------------
         * Draw value.
         * ----------------------------------------------
         */

        dc.setColor(
            0xFFFF00,
            Graphics.COLOR_TRANSPARENT
        );

        dc.drawText(
            orb[:x] + 25,
            orb[:y] + 25,
            font,
            valueText,
            Graphics.TEXT_JUSTIFY_CENTER
        );
    }
}


/*
 * ========================================================
 * RESOURCE CACHE
 * ========================================================
 *
 * Remembers the last loaded resource bitmap. If the requested
 * resource ID has not changed, reuse the existing image rather
 * than loading it again.
 *
 * Used by the metric orbs and battery indicator.
 */

// Cache the last loaded bitmap by resource ID. This reduces repeated
// loadResource calls on redraws; callers own separate caches so changing
// one orb's image cannot accidentally replace another orb's cached image.
class ResourceCache {

    var resourceId = null;
    var image = null;

    function initialize() {
        resourceId = null;
        image = null;
    }

    function get(newResourceId) {

        if (newResourceId != resourceId) {

            image = WatchUi.loadResource(
                newResourceId
            );

            resourceId = newResourceId;
        }

        return image;
    }
}
