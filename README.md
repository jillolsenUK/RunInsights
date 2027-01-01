# Run Insights

A Garmin data field for runners, free for noncommercial use. It puts your pace, distance, time, heart
rate, cadence and **predicted finish time** on one screen, for any race from 5K to a 100 km ultra and
beyond.

| 5K | Marathon |
|---|---|
| ![Run Insights during a 5K, with a predicted finish of 25:33](screen-5k.png?v=5) | ![Run Insights during a marathon, with a predicted finish of 3:46:51](screen-marathon.png?v=5) |

- [What you see](#what-you-see)
- [Install](#install)
- [Add it to your run screen](#add-it-to-your-run-screen)
- [Settings](#settings)
- [How the finish time is predicted](#how-the-finish-time-is-predicted)
- [Supported watches](#supported-watches)
- [Troubleshooting](#troubleshooting)
- [For developers](#for-developers)
- [License](#license)

## What you see

| Place | Shows by default | Can you change it? |
|---|---|---|
| Top | Time of day | No |
| Main number | Current pace | Yes |
| Left arc | Heart rate and zone | No |
| Right arc | Cadence (steps per minute) | No |
| Bar above the main number | Progress through the race | No |
| Top left | Distance | Yes |
| Top right | Timer | Yes |
| Bottom left | Average pace | Yes |
| Bottom right | Predicted finish | No |
| Bottom line | Current lap and its average pace | Yes |

Kilometres or miles, and your heart rate zones, come from your watch's own settings.

## Install

Run Insights isn't in the Connect IQ store yet, so you build it for your watch and copy it over.
It takes a few steps the first time.

**1. Set up your computer**

1. Install [Visual Studio Code](https://code.visualstudio.com) and a Java JDK, such as
   [Temurin 17](https://adoptium.net).
2. Install Garmin's [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/). Sign in
   with a Garmin account, download the latest SDK, and download your watch under **Devices**.
3. In VS Code, install Garmin's **Monkey C** extension.
4. Press **Ctrl+Shift+P** (**Cmd+Shift+P** on a Mac) and run **Monkey C: Generate a Developer Key**.
   Keep the key private and don't add it to a repository.

**2. Build it**

1. Download this repository (**Code > Download ZIP**, then unzip it) or clone it:

   ```
   git clone https://github.com/jillolsenUK/RunInsights.git
   ```

2. Open the folder in VS Code.
3. Press **Ctrl+Shift+P**, run **Monkey C: Build for Device**, then pick your exact watch and an
   output folder. This creates a `.prg` file.

**3. Copy it to your watch**

1. Connect the watch by USB. On a Mac you may need an app such as OpenMTP to see its files.
2. Copy the `.prg` file into the watch's `GARMIN/Apps` folder.
3. Unplug the watch and give it a moment to install.

A `.prg` file only works on the watch it was built for. To update, build again and replace the file.

## Add it to your run screen

Names vary a little between watches. On a Fenix 8:

1. Press **START** and choose **Run**, but don't start the activity.
2. Hold **UP** to open the menu, then choose **Run Settings > Data Screens > Add New**.
3. Pick the layout with **one field**.
4. Choose **Connect IQ > Run Insights**.

Use the one-field layout. If Run Insights shares a screen with other fields, it shows only the
predicted finish.

## Settings

Open the Run Insights settings on the watch. Changes are saved as you make them.

### Race distance

Choose 5 km, 10 km, 15 km, 10 miles, half marathon, marathon, 50 km or **Custom**. It starts on
half marathon.

**Custom** takes any distance from 0.40 to 999.99 km. The digit you're changing is orange:

| Button | What it does |
|---|---|
| **UP** / **DOWN** | Changes the digit |
| **START** | Moves to the next digit, and saves on the last one |
| **BACK** | Returns to the previous digit, and leaves without saving on the first one |

For example, `008.54` is 8.54 km. Saving `000.00` clears your custom distance.

The label under the predicted finish shows your race: `EST 5K`, `EST HALF`, `EST FULL`, or a custom
distance such as `EST 8.54K`.

### Estimate update

How often the predicted finish changes: every 1, 5, 10, **15**, 30 or 60 seconds. It starts on 15.

### Screen fields

**Main number**, **Top left**, **Top right**, **Bottom left** and **Bottom line** can each show any
of these:

| Type | Fields |
|---|---|
| Pace | Current, average, best, last 1 km |
| Distance and time | Distance, distance left, timer, elapsed time, predicted finish, time of day |
| Laps | Lap pace, lap distance, lap time, last lap pace, last lap time |
| Heart rate | Current, average, maximum, zone |
| Cadence | Current, average, maximum |
| Speed | Current, average, stride length |
| Power | Current, average, maximum |
| Elevation | Elevation, total ascent, total descent |
| Other | Calories, training effect, battery |

A field shows dashes if your watch or sensors don't provide it. Garmin doesn't share some of its own
measurements with apps, such as stamina and ground contact time, so those aren't available.

### Colors

Each number on the screen can have its own color: white, yellow, orange, red, pink, purple, blue, cyan,
green or gray. They all start white. Choose **Colors**, then the place, then a color. The color belongs
to the place on the screen, so it stays if you change the field shown there.

Heart rate and cadence keep their zone colors.

### Laps

Laps follow your watch. A new one starts when you press **LAP**, when Auto Lap triggers, or when a
workout step ends.

## How the finish time is predicted

```
finish = time so far + distance left x expected pace
expected pace = half your average pace + half your pace over the last 1 km
```

**Example:** you're 3 km into a 5K in 16:30, an average of 5:30 per km, and ran the last 1 km at 5:10.
Your expected pace is 5:20, so the last 2 km should take 10:40 and your predicted finish is **27:10**.

- It appears after 100 m, and is less steady until you've run 1 km.
- When you reach the race distance, it stops at your finish time, even if you keep running.
- Paused time isn't counted. Your official race time would include it.
- It doesn't allow for hills ahead, tiredness or a fast finish.
- GPS distance is rarely exact, so the watch may reach the race distance slightly before or after the
  real finish line.

### Courses

If a course is loaded, the prediction uses the distance left on the course, and the label reads
**EST COURSE**. Set your race distance as well: some watches report the distance to the next turn
instead of the end. If that happens, Run Insights is designed to switch back to your chosen race.
This hasn't been confirmed on a real course yet.

## Supported watches

| Family | Models |
|---|---|
| Fenix | 6 Pro, 7, 8, E and 9 series |
| Forerunner | 70, 165, 170, 255, 265, 570, 745, 945, 955, 965, 970 |
| epix | Gen 2 and Pro (Gen 2) |
| Enduro | 2, 3 and 4 |
| Venu | 2, 3 and 4 series |
| vívoactive | 5 and 6 |

Many tactix, quatix and D2 models work too, because they share a build with one of these.
[manifest.xml](manifest.xml) has the full list.

It's developed for the **Fenix 8 51mm AMOLED** and used on a real one. It has also been tested for the
**Fenix 8 43mm** and **Forerunner 965**, but only in Garmin's simulator. The current version hasn't been tested on the other
models, so please open an issue if something looks wrong on yours.

## Troubleshooting

| Problem | Try this |
|---|---|
| Run Insights isn't in the Connect IQ list | Restart the watch. Check that the `.prg` is in `GARMIN/Apps` and was built for your exact model. |
| Only the predicted finish shows | Use a data screen with one field. |
| The finish shows `--:--` | Run at least 100 m with the timer on. |
| The heart rate zone looks wrong | Check the running heart rate zones in your watch's user profile. |
| VS Code says `spawn java ENOENT` | Install a Java JDK, then restart VS Code. |

## For developers

Written in Monkey C. To try it without a watch, open a file in `source/` and press **F5** to start the
simulator.

| Path | Contents |
|---|---|
| `source/RacePaceView.mc` | Draws the screen |
| `source/RaceModel.mc` | Race maths: prediction, laps and courses |
| `source/Metric.mc` | The available fields, with their labels and values |
| `source/RaceMenu.mc` | Settings menus on the watch |
| `source/DistancePicker.mc` | Custom distance selector |
| `source/Colors.mc` | Number colors and their menus |
| `source/Races.mc`, `Slots.mc`, `Updates.mc` | Saved settings |
| `resources/` | Text, settings and the default icon |
| `resources-round-*/` | Fonts for each screen size |
| `resources-fenix847mm/` | 65x65 icon for the Fenix 8 AMOLED 47mm and 51mm |
| `tools/MakeFonts.java` | Rebuilds the fonts and icons: run `java tools/MakeFonts.java` from the project folder |

Some files still use the app's original name, Race Pace.

## License

Run Insights is under the [PolyForm Noncommercial License 1.0.0](LICENSE), also available at
<https://polyformproject.org/licenses/noncommercial/1.0.0>.

- **You can** use, change and share it for any noncommercial purpose, such as your own running, hobby
  projects, study or research. Charities, schools and public organizations can use it too.
- **You can't** use it commercially, such as by selling it or including it in a paid product, without
  separate permission.
- **If you share it,** include the license or a link to it, along with this notice:

```
Required Notice: Copyright 2026 jillolsenUK (https://github.com/jillolsenUK/RunInsights)
```

This is a summary. The license itself is what applies.

The Barlow fonts aren't covered by this license. They're under the SIL Open Font License; see
`tools/fonts`.

Run Insights isn't made or endorsed by Garmin.
