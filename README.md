# Old School RuneScape Garmin Watch Face

An unofficial **Old School RuneScape-inspired watch face for Garmin Connect IQ**, built in Monkey C. It is **not affiliated with, endorsed by, or sponsored, by Jagex.**

Designed primarily for the **Garmin Venu Sq 2**, with an OSRS-style interface featuring a minimap, status orbs, and familiar RuneScape-inspired visual elements.

---
## 1. Features

### A. Main display

* Activity stats: heart rate, steps, body battery, calories, stress score
* Current date & time
* Current weather and temperature
* Current weather data (UV, air quality, humidity, wind speed)
* Minimap-style personalisable image
* Compass (based on current heading/direction)
* Notification reminder
* Battery level
* Personalised reminders / events

---

### B. Status orbs

The watch face uses familiar OSRS-inspired sprites to display Garmin data:

| Orb           | Garmin data                   |
| ------------- | ----------------------------- |
| ❤️ Hitpoints  | Heart rate                    |
| 🟡 Run energy | Steps                         |
| ⭐ Prayer    | Body Battery           |
| 🔥 Firemaking | Calories                      |
| 🧠 Clarity of Thought | Stress Score                |

Values are formatted to fit the available space, including abbreviated values such as "7.3K" for 1.0K-9.9K, and "35K" for 10K+.

Orb images can update based on given thresholds. To demonstrate this behaviour, the orbs currently turn grey, and metric data hidden, if the watch is not worn (i.e., heart rate is null) or there is no data is missing for any other reason (e.g., stress score is 'null' during exercise). 

For example, the code could easily be updated to turn the HP sprite green (i.e., poison) if Heart Rate falls below 50. It would only require a new image in `/drawables/metrics`, an accompaying update to `metrics.xml`, and the threshold/image added in the code section where the Heart Rate data is written/drawn.

---

### C. Weather Sprites & Metrics

The watch face uses familiar OSRS-inspired sprites to display Garmin data. They are all AI-generated images, prompted with inspiration from the OSRS 2D art style for the spellbook and prayer sprites. They are created from 1-3 layers of sprites (e.g., rain is generated from `cloud-dark.png` and `rain.png`)


Temperature, Humidity, and Wind Speed are derived from Garmin-native functionality. UV Index, and Air Quality, are taken from [Open Meteo](https://open-meteo.com/); calls are made every 15 minutes to safely remain under the individual usage daily limit of 10,000 API calls/requests.

---

### D. Personalised Minimap Images

You can replace the central map image in `drawables/map/map-image.png`, with a **185x185 circular** image of your own.

Under certain conditions, the bottom right of the minimap will display up to two additional personalisable images. At present: one is used to notify you at night of the current phase of the moon (and ±15 mins at sunset/sunrise), using an approximated lunar calendar/cycle; and the other is a placeholder for additional custom events (currently defaults to the zodiac calendar, as an example). These can be overriden/further customised with special events in `SpecialEvents.mc`.

---

## 2. Garmin Information
### A. Functionality

The watch face is designed to make use of Garmin's available sensor and activity data, including:

* Heart rate
* Steps
* Calories
* Body battery
* Stress score
* Compass / heading
* Notifications
* Battery status
* Weather data (temperature, weather, humidity, wind speed)

The watch face uses open-source API data to derive UV Index, and Air Quality, scores

Some features may behave differently depending on the Garmin device and the data available through Connect IQ. **Location Services (either exact, or approximate) are necessary for the weather-related functionality to work.** 

I've tried to handle errors/missing location permissions for metrics/images by default them to "..." in those circumstances. However, some may have slipped through and could crash the watch face upon first-load/initialisation. It's easy enough to revert back and try again once permissions are enabled and/or connections are restored.

---

### B. Supported Devices

The project is currently developed and tested primarily on:

* **Garmin Venu Sq 2**

The project may work on other Connect IQ devices, but compatibility has not been tested.

If you want to try it on another device, you may need to modify the device targets in `manifest.xml` and/or adjust graphics to accommodate different screen sizes and hardware capabilities.

---
## 3. Installation

### A. Option 1 — Install a built `.prg` file

Connect your watch to your laptop, and navigate to: THISPC/`<watch>`/APPS/ and copy the `garminosrs.prg` from this repository to replicate the watch face and functionality as-is. It should automatically update your existing watch face.

### B. Option 2 — Build from source

This project requires:

* Garmin Connect IQ SDK
* Visual Studio Code
* Garmin Monkey C extension
* A Garmin developer key

Clone the repository:

```bash
git clone https://github.com/d13y/garmin-osrs-venusq2.git
```

Open the project in Visual Studio Code and use the Monkey C extension to build it for your target device.

The project was developed using the Garmin Connect IQ SDK and tested using the Venu Sq 2 simulator.

---

## 4. Project Structure

```text
garmin/
│
├── source/
│   ├── WatchFace.mc
│   └── ...
│
├── resources/
│   ├── drawables/
│   ├── fonts/
│
├── manifest.xml
├── monkey.jungle
├── LICENSE
└── README.md
```

The exact structure may change as development continues.

---

## 5. Licence

See [`LICENSE`](LICENSE) for the full licence text.

## A. Source Code

The original source code written for this project is licensed under the **MIT License**.

You are free to:

* use the code
* copy the code
* modify the code
* incorporate it into your own projects
* distribute your modifications
* use it commercially

subject to the terms of the MIT License.

---

## B. Artwork and Third-Party Assets

The license does **not** grant permission to use, copy, modify or redistribute third-party artwork or other assets included with the project.

Some of the graphical assets are derived from or originate from **Old School RuneScape / RuneScape** and are the property of their respective rights holders. These assets were not created by me and are **not being released under the MIT License**.

This may include, but is not necessarily limited to:

* RuneScape/OSRS sprites
* Fonts
* Minimap artwork
* Other RuneScape-derived graphics

Note that the weather sprite set are not assets originating from Old School Runescape. All weather sprites were AI-generated and released as such under the MIT License.

If you use the source code to create your own project, please replace any protected assets with artwork that you have created yourself or that you have appropriate permission to use.

### C. Important

Please check the applicable rights and permissions before redistributing any third-party assets.

---

## 6. Jagex / RuneScape

Old School RuneScape, RuneScape and associated intellectual property are owned by their respective rights holders.

This project is an **unofficial fan project** and is not affiliated with, endorsed by, or sponsored by Jagex.

---

## 7. Contributions

This is a personal, one-off project and is not intended to be actively maintained or developed as a community project.

The source code is made available under the MIT License so that others are free to use, modify, and build upon it for their own projects.

However, I do not intend to accept pull requests, feature requests, change requests, or other contributions to this repository. Issues may also not be monitored or responded to.

You're very welcome to fork the project and make your own changes.

---

## 8. Disclaimer

This project is provided for personal and educational purposes and is provided **"as is"**, without warranty of any kind.

Use of the project is at your own risk.

The developer is not responsible for any damage, data loss, device issues, or other consequences arising from the use of this project.

---

## 9. Roadmap

Potential future improvements include:

* [ ] Additional Garmin device support
* [ ] Improved compass behaviour
* [ ] More watch-face customisation options
* [ ] Additional OSRS-inspired layouts

---

## 10. Credits

### A. Code

Developed by **[RSN: d13y]**, with teachings and code refactoring from ChatGPT.

### B. RuneScape / OSRS

RuneScape and Old School RuneScape assets are property of their respective rights holders.

This project is not affiliated with or endorsed by Jagex.

### C. Garmin

Built using the **Garmin Connect IQ SDK** and Monkey C.

Garmin and Connect IQ are trademarks of Garmin Ltd. or its subsidiar.

### D. Open Meteo

UV, and Air Quality, Index are dervied using the **Open Meteo Open-Source API** for individual use only.
