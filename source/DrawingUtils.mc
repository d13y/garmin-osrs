/*
 * Small, reusable drawing primitives shared by the watch face.
 *
 * These helpers handle bitmap placement, rotation, and custom pixels.
 * Keep data retrieval and feature-specific decisions in their own
 * modules; these functions should focus on how something is drawn.
 */

using Toybox.Graphics;
using Toybox.Math;

module DrawingUtils {

    /*
     * ========================================================
     * DRAW DEGREE SYMBOL
     * ========================================================
     *
     * Draws the small pixel used as a degree-symbol substitute
     * because the watch-face font does not include that glyph.
     */

    function drawDegreeSymbol(dc, x, y) {

        dc.fillRectangle(
            x,
            y,
            2,
            2
        );
    }


    /*
     * ========================================================
     * DRAW AN ICON INSIDE AN ORB
     * ========================================================
     *
     * Draws the supplied orb background, then centres the
     * supplied icon over it. Coordinates refer to the top-left
     * corner of the background bitmap.
     */

    function drawOrbEvent(dc, x, y, icon, orbBackground) {

        dc.drawBitmap(
            x,
            y,
            orbBackground
        );

        drawBitmapCentered(
            dc,
            x + 18,
            y + 18,
            icon
        );
    }


    /*
     * ========================================================
     * DRAW CENTERED BITMAPS
     * ========================================================
     *
     * Forces a bitmap to be drawn from its centre point,
     * rather than the top left pixel
     */

    function drawBitmapCentered(dc, cx, cy, bitmap) {
        var x = cx - (bitmap.getWidth() / 2);
        var y = cy - (bitmap.getHeight() / 2);
        dc.drawBitmap(x, y, bitmap);
    }   

    /*
     * ========================================================
     * DRAW ROTATED TEXT
     * ========================================================
     *
     * Draws text onto a temporary bitmap and then rotates
     * that bitmap.
     *
     * The rotation behaviour is kept the same as the
     * previously working version.
     */

    // Monkey C text cannot be rotated directly here, so render it into
    // a bitmap buffer first and rotate that bitmap. The caller should
    // reuse its buffer rather than allocate a new one on every redraw.
    function drawRotatedText(
        dc,
        x,
        y,
        font,
        text,
        rotation,
        buffer,
        anchor
    ) {

        var bufferDc = buffer.getDc();


        // --------------------------------------------------------
        // Clear buffer
        // --------------------------------------------------------

        bufferDc.setColor(
            Graphics.COLOR_TRANSPARENT,
            Graphics.COLOR_TRANSPARENT
        );

        bufferDc.clear();


        // --------------------------------------------------------
        // Text colour
        // --------------------------------------------------------

        bufferDc.setColor(
            0xFFFF00,
            Graphics.COLOR_TRANSPARENT
        );


        // --------------------------------------------------------
        // Measure the actual text
        // --------------------------------------------------------

        var dimensions =
            bufferDc.getTextDimensions(
                text,
                font
            );

        var textWidth =
            dimensions[0].toFloat();

        var textHeight =
            dimensions[1].toFloat();


        // --------------------------------------------------------
        // Draw text centred in the buffer
        // --------------------------------------------------------

        bufferDc.drawText(
            50,
            20,
            font,
            text,
            Graphics.TEXT_JUSTIFY_CENTER |
            Graphics.TEXT_JUSTIFY_VCENTER
        );


        // --------------------------------------------------------
        // Existing rotation
        //
        // rotation = -2
        // therefore:
        //
        //     PI / -2 = -90 degrees
        //
        // Keep this exactly as it was.
        // --------------------------------------------------------

        var transform =
            new Graphics.AffineTransform();

        transform.rotate(
            Math.PI.toFloat() /
            rotation.toFloat()
        );

        transform.translate(
            -50.0,
            -20.0
        );


        // --------------------------------------------------------
        // Find the requested corner relative to the
        // centre of the text.
        //
        // The text is centred at:
        //
        //     50, 20
        //
        // Therefore:
        //
        // START = bottom-left
        // END   = bottom-right
        // --------------------------------------------------------

        var cornerX;
        var cornerY =
            textHeight / 2.0;


        if (anchor == 0) {

            // Bottom-left of text

            cornerX =
                -(textWidth / 2.0);

        } else {

            // Bottom-right of text

            cornerX =
                textWidth / 2.0;
        }


        // --------------------------------------------------------
        // Rotate that corner by -90 degrees.
        //
        // x' = x cos(theta) - y sin(theta)
        // y' = x sin(theta) + y cos(theta)
        // --------------------------------------------------------

        var angle =
            Math.PI.toFloat() /
            rotation.toFloat();

        var rotatedX =
            cornerX * Math.cos(angle) -
            cornerY * Math.sin(angle);

        var rotatedY =
            cornerX * Math.sin(angle) +
            cornerY * Math.cos(angle);


        // --------------------------------------------------------
        // Position the bitmap so that the requested corner
        // lands exactly on x/y.
        // --------------------------------------------------------

        dc.drawBitmap2(
            x - rotatedX,
            y - rotatedY,
            buffer,
            {
                :transform => transform,
                :filterMode => Graphics.FILTER_MODE_POINT
            }
        );
    }

    /*
     * ========================================================
     * DRAW ROTATED BITMAP
     * ========================================================
     *
     * Draws a bitmap rotated around its centre.
     *
     * The native bitmap buffer is supplied by the main
     * watch-face class and reused between updates.
     */

    function drawRotatedBitmap(
        dc,
        x,
        y,
        bitmap,
        rotation,
        buffer
    ) {

        var bufferDc = buffer.getDc();


        // Clear the buffer

        bufferDc.setColor(
            Graphics.COLOR_TRANSPARENT,
            Graphics.COLOR_TRANSPARENT
        );

        bufferDc.clear();


        // Draw original bitmap into native buffer

        bufferDc.drawBitmap(
            0,
            0,
            bitmap
        );


        // Create rotation transform

        var transform = new Graphics.AffineTransform();

        transform.rotate(
            rotation.toFloat()
        );


        // Centre of 10 × 18 bitmap
        //
        // The centre falls between pixels at 4.5, 8.5

        transform.translate(
            -4.5,
            -8.5
        );


        // Draw rotated bitmap

        dc.drawBitmap2(
            x,
            y,
            buffer,
            {
                :transform => transform,
                :filterMode => Graphics.FILTER_MODE_POINT
            }
        );
    }


    /*
     * ========================================================
     * DRAW MINUTE BORDER
     * ========================================================
     *
     * Draws the yellow border around the screen based on
     * the current second.
     *
     * The border progresses clockwise from the centre of
     * the top edge.
     */

    function drawMinuteBorder(dc, second) {

        var width = dc.getWidth();
        var height = dc.getHeight();

        var thickness = 2;

        var topHalf = width / 2;
        var rightLength = height;
        var bottomLength = width;
        var leftLength = height;


        /*
         * Total perimeter travelled by the progress bar.
         */

        var perimeter =
            topHalf +
            rightLength +
            bottomLength +
            leftLength +
            topHalf;


        /*
         * Convert the current second into distance travelled
         * around the perimeter.
         */

        var progress =
            perimeter *
            second /
            60.0;


        dc.setColor(
            0xFFFF00,
            Graphics.COLOR_TRANSPARENT
        );


        /*
         * ----------------------------------------------------
         * TOP RIGHT
         * ----------------------------------------------------
         */

        if (progress > 0) {

            var topRightProgress = progress;

            if (topRightProgress > topHalf) {
                topRightProgress = topHalf;
            }

            dc.fillRectangle(
                width / 2,
                0,
                topRightProgress,
                thickness
            );
        }


        /*
         * ----------------------------------------------------
         * RIGHT
         * ----------------------------------------------------
         */

        if (progress > topHalf) {

            var rightProgress =
                progress -
                topHalf;

            if (rightProgress > rightLength) {
                rightProgress = rightLength;
            }

            dc.fillRectangle(
                width - thickness,
                0,
                thickness,
                rightProgress
            );
        }


        /*
         * ----------------------------------------------------
         * BOTTOM
         * ----------------------------------------------------
         */

        if (
            progress >
            topHalf +
            rightLength
        ) {

            var bottomProgress =
                progress -
                topHalf -
                rightLength;

            if (bottomProgress > bottomLength) {
                bottomProgress = bottomLength;
            }

            dc.fillRectangle(
                width - bottomProgress,
                height - thickness,
                bottomProgress,
                thickness
            );
        }


        /*
         * ----------------------------------------------------
         * LEFT
         * ----------------------------------------------------
         */

        if (
            progress >
            topHalf +
            rightLength +
            bottomLength
        ) {

            var leftProgress =
                progress -
                topHalf -
                rightLength -
                bottomLength;

            if (leftProgress > leftLength) {
                leftProgress = leftLength;
            }

            dc.fillRectangle(
                0,
                height - leftProgress,
                thickness,
                leftProgress
            );
        }


        /*
         * ----------------------------------------------------
         * TOP LEFT
         * ----------------------------------------------------
         */

        if (
            progress >
            topHalf +
            rightLength +
            bottomLength +
            leftLength
        ) {

            var topLeftProgress =
                progress -
                topHalf -
                rightLength -
                bottomLength -
                leftLength;

            if (topLeftProgress > topHalf) {
                topLeftProgress = topHalf;
            }

            dc.fillRectangle(
                width / 2 - topHalf,
                0,
                topLeftProgress,
                thickness
            );
        }
    }
}